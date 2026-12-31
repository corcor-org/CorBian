#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
"""CorBian automated SEO and consistency check.

Standard library only (Python 3.8+). Read-only: performs HTTP GET requests and
writes only the JSON/Markdown report paths explicitly requested by the caller.

Examples:
    python3 seo_check.py --base-url https://corbian.corcor.org \
        --json-out seo-check-live.json --md-out seo-check-live.md
    python3 seo_check.py --self-test
"""
from __future__ import annotations

import argparse
import concurrent.futures
import dataclasses
import datetime as _dt
import hashlib
import json
import re
import ssl
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from pathlib import Path
from typing import Any, Callable, Dict, Iterable, List, Optional, Sequence, Tuple

VERSION = "1.0.0"
DEFAULT_BASE = "https://corbian.corcor.org"
USER_AGENT = "CorBianSEOAudit/%s (+https://corbian.corcor.org/; read-only automated audit)" % VERSION
REDIRECT_CODES = {301, 302, 303, 307, 308}
MAX_BODY = 8 * 1024 * 1024
STATUS_RANK = {"PASS": 0, "SKIP": 1, "WARN": 2, "FAIL": 3}

# Paths that are generic archives/listings rather than a translated article.
# Used by the hreflang check: an article must never declare a generic news list
# as its French/Spanish/Russian translation.
_LANG_PREFIX = r"(?:de|zh|fr|es|ru)"
GENERIC_LIST_PATH_RE = re.compile(
    r"^(?:"
    r"/news|"
    r"/" + _LANG_PREFIX + r"/news|"
    r"/(?:category|tag|author)(?:/.*)?|"
    r"/" + _LANG_PREFIX + r"/(?:category|tag|author)(?:/.*)?|"
    r"/(?:news|" + _LANG_PREFIX + r"/news)/page/\d+|"
    r"/page/\d+"
    r")$",
    re.IGNORECASE,
)
GENERIC_LIST_QUERY_RE = re.compile(r"(?:^|&)(?:s|paged)=[^&]+", re.IGNORECASE)
UNCATEGORIZED_RE = re.compile(r"(?:^|/)category/uncategorized(?:/|$)", re.IGNORECASE)
BCP47_RE = re.compile(r"^[A-Za-z]{2,3}(?:-[A-Za-z0-9]{2,8})*$")
CANONICAL_FIELD_KEYS = ("url", "@id", "sameAs", "logo", "image", "installUrl", "license", "contentUrl", "embedUrl")


# ---------------------------------------------------------------------------
# HTTP client
# ---------------------------------------------------------------------------
class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):  # noqa: D401
        return None


@dataclasses.dataclass
class HttpResponse:
    requested_url: str
    status: int
    final_url: str
    headers: Dict[str, str]
    body: str
    body_bytes: int
    sha256: str
    history: List[Dict[str, Any]]
    elapsed_ms: int
    error: Optional[str] = None


class HttpClient:
    def __init__(self, timeout: float = 30.0):
        self.timeout = timeout
        context = ssl.create_default_context()
        self._opener = urllib.request.build_opener(
            urllib.request.HTTPSHandler(context=context),
            urllib.request.HTTPHandler(),
            _NoRedirect(),
        )
        self._cache: Dict[Tuple[str, str], HttpResponse] = {}
        self._lock = threading.Lock()

    def fetch(self, url: str, method: str = "GET", use_cache: bool = True) -> HttpResponse:
        key = (method, url)
        if use_cache:
            with self._lock:
                cached = self._cache.get(key)
            if cached is not None:
                return cached
        result = self._fetch_uncached(url, method)
        if use_cache:
            with self._lock:
                self._cache[key] = result
        return result

    def _fetch_uncached(self, url: str, method: str = "GET", max_redirects: int = 8) -> HttpResponse:
        started = time.monotonic()
        requested = url
        current = url
        history: List[Dict[str, Any]] = []
        headers: Dict[str, str] = {}
        raw = b""
        status = 0
        error: Optional[str] = None

        for hop in range(max_redirects + 1):
            req = urllib.request.Request(
                current,
                method=method,
                headers={
                    "User-Agent": USER_AGENT,
                    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,text/plain;q=0.9,*/*;q=0.5",
                    "Accept-Language": "en-US,en;q=0.8",
                    "Cache-Control": "no-cache",
                },
            )
            try:
                resp = self._opener.open(req, timeout=self.timeout)
                status = int(getattr(resp, "status", resp.getcode()))
                headers = {k.lower(): v for k, v in resp.headers.items()}
                raw = resp.read(MAX_BODY) if method != "HEAD" else b""
                resp.close()
            except urllib.error.HTTPError as exc:
                status = int(exc.code)
                headers = {k.lower(): v for k, v in (exc.headers or {}).items()}
                try:
                    raw = exc.read(MAX_BODY) if method != "HEAD" else b""
                except Exception:
                    raw = b""
                exc.close()
            except Exception as exc:  # DNS, TLS, timeout, connection reset
                status = 0
                error = "%s: %s" % (type(exc).__name__, exc)
                break

            location = headers.get("location")
            if status in REDIRECT_CODES and location and hop < max_redirects:
                nxt = urllib.parse.urljoin(current, location)
                history.append({"status": status, "from": current, "to": nxt})
                current = nxt
                continue
            if status in REDIRECT_CODES and location and hop >= max_redirects:
                error = "too many redirects (more than %d)" % max_redirects
            break

        charset = "utf-8"
        ctype = headers.get("content-type", "")
        m = re.search(r"charset\s*=\s*[\"']?([^;\"'\s]+)", ctype, re.IGNORECASE)
        if m:
            charset = m.group(1).strip()
        try:
            body = raw.decode(charset, errors="replace")
        except LookupError:
            body = raw.decode("utf-8", errors="replace")

        return HttpResponse(
            requested_url=requested,
            status=status,
            final_url=current,
            headers=headers,
            body=body,
            body_bytes=len(raw),
            sha256=hashlib.sha256(raw).hexdigest(),
            history=history,
            elapsed_ms=int((time.monotonic() - started) * 1000),
            error=error,
        )


# ---------------------------------------------------------------------------
# HTML parsing
# ---------------------------------------------------------------------------
class PageParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.html_lang: Optional[str] = None
        self.base_href: Optional[str] = None
        self.title_parts: List[str] = []
        self.h1_texts: List[str] = []
        self.meta_descriptions: List[str] = []
        self.meta_robots: List[str] = []
        self.canonicals: List[str] = []
        self.hreflangs: List[Dict[str, str]] = []
        self.jsonld_blocks: List[str] = []
        self._template_depth = 0
        self._in_title = False
        self._h1_depth = 0
        self._h1_buf: List[str] = []
        self._script_kind: Optional[str] = None
        self._script_buf: List[str] = []

    def handle_starttag(self, tag: str, attrs: List[Tuple[str, Optional[str]]]) -> None:
        t = tag.lower()
        d = {k.lower(): (v or "") for k, v in attrs}
        if t == "template":
            self._template_depth += 1
            return
        if self._template_depth:
            return
        if t == "html" and self.html_lang is None:
            self.html_lang = d.get("lang", "").strip() or None
        elif t == "base" and self.base_href is None and d.get("href"):
            self.base_href = d["href"].strip()
        elif t == "title":
            self._in_title = True
        elif t == "h1":
            if self._h1_depth == 0:
                self._h1_buf = []
            self._h1_depth += 1
        elif t == "meta":
            name = d.get("name", "").strip().lower()
            if name == "description":
                self.meta_descriptions.append(d.get("content", ""))
            elif name == "robots":
                self.meta_robots.append(d.get("content", ""))
        elif t == "link":
            rel = d.get("rel", "").lower().split()
            if "canonical" in rel:
                self.canonicals.append(d.get("href", "").strip())
            if "alternate" in rel and "hreflang" in d:
                self.hreflangs.append({"hreflang": d.get("hreflang", "").strip(), "href": d.get("href", "").strip()})
        elif t == "script":
            stype = d.get("type", "").split(";")[0].strip().lower()
            if stype == "application/ld+json":
                self._script_kind = "ld+json"
                self._script_buf = []

    def handle_endtag(self, tag: str) -> None:
        t = tag.lower()
        if t == "template":
            self._template_depth = max(0, self._template_depth - 1)
            return
        if self._template_depth:
            return
        if t == "title":
            self._in_title = False
        elif t == "h1" and self._h1_depth:
            self._h1_depth -= 1
            if self._h1_depth == 0:
                self.h1_texts.append(" ".join("".join(self._h1_buf).split()))
        elif t == "script" and self._script_kind == "ld+json":
            self.jsonld_blocks.append("".join(self._script_buf).strip())
            self._script_kind = None
            self._script_buf = []

    def handle_data(self, data: str) -> None:
        if self._template_depth:
            return
        if self._in_title:
            self.title_parts.append(data)
        if self._h1_depth:
            self._h1_buf.append(data)
        if self._script_kind == "ld+json":
            self._script_buf.append(data)

    @property
    def title(self) -> str:
        return " ".join("".join(self.title_parts).split())


@dataclasses.dataclass
class PageDoc:
    url: str
    response: HttpResponse
    parser: PageParser
    base_url: str
    parsed_at: str = dataclasses.field(default_factory=lambda: _utc_now())

    @property
    def ok(self) -> bool:
        return self.response.status == 200

    @property
    def html_lang(self) -> Optional[str]:
        return self.parser.html_lang


def _utc_now() -> str:
    return _dt.datetime.now(_dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def parse_html_doc(url: str, response: HttpResponse) -> PageDoc:
    parser = PageParser()
    try:
        parser.feed(response.body)
        parser.close()
    except Exception:
        # Keep whatever was parsed; malformed HTML is not a fatal audit error.
        pass
    base_url = urllib.parse.urljoin(response.final_url or url, parser.base_href or "")
    return PageDoc(url=url, response=response, parser=parser, base_url=base_url)


# ---------------------------------------------------------------------------
# URL / content helpers
# ---------------------------------------------------------------------------
def normalize_url(url: str) -> str:
    """Normalize scheme/host, drop fragments and default ports, collapse slash."""
    try:
        parts = urllib.parse.urlsplit(url.strip())
    except Exception:
        return url.strip()
    scheme = parts.scheme.lower()
    host = (parts.hostname or "").lower()
    try:
        port = parts.port
    except ValueError:
        port = None
    if port and not ((scheme == "http" and port == 80) or (scheme == "https" and port == 443)):
        netloc = "%s:%d" % (host, port)
    else:
        netloc = host
    path = parts.path or "/"
    if len(path) > 1:
        path = path.rstrip("/")
    return urllib.parse.urlunsplit((scheme, netloc, path, parts.query, ""))


def same_url(a: str, b: str) -> bool:
    return normalize_url(a) == normalize_url(b)


def is_http_url(url: str) -> bool:
    p = urllib.parse.urlsplit(url)
    return p.scheme in ("http", "https") and bool(p.netloc)


def is_generic_list_url(url: str) -> bool:
    parts = urllib.parse.urlsplit(url)
    path = parts.path or "/"
    if len(path) > 1:
        path = path.rstrip("/")
    if GENERIC_LIST_PATH_RE.match(path):
        return True
    if GENERIC_LIST_QUERY_RE.search(parts.query or ""):
        return True
    return False


def is_uncategorized_url(url: str) -> bool:
    return bool(UNCATEGORIZED_RE.search(urllib.parse.urlsplit(url).path or ""))


def lang_matches(code: str, html_lang: str) -> bool:
    c = (code or "").strip().lower().replace("_", "-")
    h = (html_lang or "").strip().lower().replace("_", "-")
    if not c or not h:
        return False
    return h == c or h.startswith(c + "-") or c.startswith(h + "-")


def classify_canonical(page_url: str, base_url: str, canonicals: Sequence[str]) -> Dict[str, Any]:
    """Check canonical structure and self-reference (no network access)."""
    clean = [str(x).strip() for x in canonicals]
    expected = page_url
    if not clean:
        return {
            "status": "FAIL",
            "message": "Missing canonical link.",
            "evidence": {"expected": expected, "found": []},
        }
    if len(clean) > 1:
        return {
            "status": "FAIL",
            "message": "Multiple canonical links (%d); exactly one self-referencing canonical is required." % len(clean),
            "evidence": {"expected": expected, "found": clean},
        }
    raw = clean[0]
    if not raw:
        return {"status": "FAIL", "message": "Canonical link has an empty href.", "evidence": {"expected": expected, "found": [raw]}}
    resolved = urllib.parse.urljoin(page_url, raw)
    if not is_http_url(resolved):
        return {
            "status": "FAIL",
            "message": "Canonical is not an absolute HTTP(S) URL: %r" % raw,
            "evidence": {"expected": expected, "found": [raw], "resolved": resolved},
        }
    if same_url(resolved, page_url):
        return {
            "status": "PASS",
            "message": "Canonical is self-referencing.",
            "evidence": {"expected": expected, "canonical": resolved},
        }

    # A real mismatch: describe it so wrong canonicals are easy to triage.
    exp_parts = urllib.parse.urlsplit(page_url)
    got_parts = urllib.parse.urlsplit(resolved)
    exp_path = (exp_parts.path or "/").rstrip("/") or "/"
    got_path = (got_parts.path or "/").rstrip("/") or "/"
    exp_seg = [x for x in exp_path.split("/") if x]
    got_seg = [x for x in got_path.split("/") if x]
    if exp_parts.netloc.lower() != got_parts.netloc.lower():
        kind = "external_host"
        label = "points to a different host"
    elif got_path == "/" and exp_path != "/":
        kind = "points_to_homepage"
        label = "points to the homepage"
    elif exp_seg and got_seg and exp_seg[0] in ("de", "zh", "fr", "es", "ru") and got_seg[0] != exp_seg[0]:
        kind = "cross_language"
        label = "points to another language version"
    else:
        kind = "points_to_other_page"
        label = "points to a different page"
    return {
        "status": "FAIL",
        "message": "Canonical is not self-referencing: it %s (%s) instead of %s." % (label, resolved, page_url),
        "evidence": {
            "expected": expected,
            "found": [raw],
            "resolved": resolved,
            "kind": kind,
            "kind_label": label,
        },
    }


def validate_jsonld_blocks(blocks: Sequence[str], html_lang: Optional[str] = None) -> Dict[str, Any]:
    """Validate JSON syntax plus basic schema.org structure of JSON-LD blocks."""
    if not blocks:
        return {"status": "FAIL", "message": "No JSON-LD block found.", "evidence": {"blocks": 0}, "types": []}
    errors: List[str] = []
    warnings: List[str] = []
    types: List[str] = []

    def collect_placeholders(value: Any, path: str = "$") -> List[str]:
        found: List[str] = []
        if isinstance(value, str):
            if "{{" in value or "}}" in value or "[object Object]" in value:
                found.append(path)
        elif isinstance(value, dict):
            for k, v in value.items():
                found.extend(collect_placeholders(v, "%s.%s" % (path, k)))
        elif isinstance(value, list):
            for i, v in enumerate(value):
                found.extend(collect_placeholders(v, "%s[%d]" % (path, i)))
        return found

    def iter_nodes(obj: Any) -> List[Any]:
        if isinstance(obj, list):
            out: List[Any] = []
            for item in obj:
                out.extend(iter_nodes(item))
            return out
        if isinstance(obj, dict):
            graph = obj.get("@graph")
            if isinstance(graph, list):
                return list(graph)
            return [obj]
        return []

    for idx, raw in enumerate(blocks, 1):
        if not raw or not raw.strip():
            errors.append("block %d is empty" % idx)
            continue
        try:
            obj = json.loads(raw)
        except json.JSONDecodeError as exc:
            errors.append("block %d invalid JSON: %s at line %s column %s" % (idx, exc.msg, exc.lineno, exc.colno))
            continue
        if not isinstance(obj, (dict, list)):
            errors.append("block %d must be a JSON object or array" % idx)
            continue
        if isinstance(obj, dict):
            context = obj.get("@context")
            if context is None:
                errors.append("block %d missing @context" % idx)
            elif "schema.org" not in json.dumps(context, ensure_ascii=False).lower():
                errors.append("block %d @context is not schema.org: %s" % (idx, str(context)[:120]))
        else:
            if not obj:
                errors.append("block %d is an empty array" % idx)
        nodes = iter_nodes(obj)
        typed = [n for n in nodes if isinstance(n, dict) and n.get("@type")]
        if not typed:
            errors.append("block %d has no node with @type" % idx)
        for node in typed:
            t = node.get("@type")
            if isinstance(t, list):
                for one in t:
                    if isinstance(one, str) and one.strip():
                        types.append(one.strip())
                    else:
                        errors.append("block %d has an invalid @type list entry" % idx)
            elif isinstance(t, str):
                types.append(t.strip())
            else:
                errors.append("block %d has an invalid @type" % idx)
            # Lightweight URL-shape check for common fields; never fail on absent fields.
            for key in CANONICAL_FIELD_KEYS:
                val = node.get(key)
                vals = val if isinstance(val, list) else [val]
                for v in vals:
                    if isinstance(v, str) and v.startswith("http") and not is_http_url(v):
                        errors.append("block %d node %s has malformed %s URL: %s" % (idx, t, key, v[:120]))
        placeholders = collect_placeholders(obj)
        if placeholders:
            errors.append("block %d contains unrendered placeholder(s) at %s" % (idx, ", ".join(placeholders[:5])))

    evidence: Dict[str, Any] = {"blocks": len(blocks), "types": types}
    if errors:
        evidence["errors"] = errors
        return {
            "status": "FAIL",
            "message": "Invalid JSON-LD: " + "; ".join(errors[:6]) + (" ..." if len(errors) > 6 else ""),
            "evidence": evidence,
            "types": types,
        }
    if warnings:
        evidence["warnings"] = warnings
        return {"status": "WARN", "message": "; ".join(warnings), "evidence": evidence, "types": types}
    return {
        "status": "PASS",
        "message": "Valid JSON-LD (%d block(s), types: %s)." % (len(blocks), ", ".join(types) or "none"),
        "evidence": evidence,
        "types": types,
    }


# ---------------------------------------------------------------------------
# Analyzer
# ---------------------------------------------------------------------------
class SeoAuditor:
    def __init__(self, base_url: str, timeout: float = 30.0, workers: int = 8, max_urls: int = 500):
        self.base = base_url.rstrip("/")
        parsed = urllib.parse.urlsplit(self.base)
        if parsed.scheme not in ("http", "https") or not parsed.netloc:
            raise ValueError("--base-url must be an absolute http(s) URL")
        self.scheme = parsed.scheme
        self.netloc = parsed.netloc
        self.host = (parsed.hostname or "").lower()
        self.timeout = timeout
        self.workers = max(1, workers)
        self.max_urls = max_urls
        self.client = HttpClient(timeout=timeout)
        self._doc_cache: Dict[str, PageDoc] = {}
        self._doc_lock = threading.Lock()
        self.global_checks: List[Dict[str, Any]] = []
        self.findings: List[Dict[str, Any]] = []
        self.pages: List[Dict[str, Any]] = []
        self._finding_keys: set = set()
        self._sitemap_page_urls: List[str] = []
        self._apt_checked: bool = False

    # -- utilities ---------------------------------------------------------
    def url(self, path: str) -> str:
        return self.base + path if path.startswith("/") else path

    def get_doc(self, url: str) -> PageDoc:
        key = url
        with self._doc_lock:
            cached = self._doc_cache.get(key)
        if cached is not None:
            return cached
        resp = self.client.fetch(url)
        doc = parse_html_doc(url, resp)
        with self._doc_lock:
            self._doc_cache.setdefault(key, doc)
            return self._doc_cache[key]

    def add_finding(self, check: str, status: str, url: str, message: str, evidence: Optional[Dict[str, Any]] = None) -> None:
        if status == "PASS":
            return
        key = (check, url, message)
        if key in self._finding_keys:
            return
        self._finding_keys.add(key)
        self.findings.append({"check": check, "status": status, "url": url, "message": message, "evidence": evidence or {}})

    def add_global(self, check: str, title: str, status: str, message: str, evidence: Optional[Dict[str, Any]] = None) -> Dict[str, Any]:
        entry = {"id": check, "title": title, "status": status, "message": message, "evidence": evidence or {}}
        self.global_checks.append(entry)
        return entry

    @staticmethod
    def worst(statuses: Iterable[str]) -> str:
        worst = "PASS"
        for s in statuses:
            if STATUS_RANK.get(s, 0) > STATUS_RANK.get(worst, 0):
                worst = s
        return worst

    # -- HTTPS -------------------------------------------------------------
    def check_https(self) -> None:
        root = self.url("/")
        resp = self.client.fetch(root)
        hsts = resp.headers.get("strict-transport-security")
        ok_base = (resp.status == 200 and not resp.error and not resp.history and urllib.parse.urlsplit(resp.final_url).scheme == "https")
        if self.scheme != "https":
            self.add_global("https_base", "HTTPS base URL", "FAIL", "Base URL does not use HTTPS: %s" % self.base, {"base_url": self.base})
            self.add_finding("https_base", "FAIL", root, "Base URL does not use HTTPS: %s" % self.base, {"base_url": self.base})
        elif ok_base:
            self.add_global(
                "https_base",
                "HTTPS base URL",
                "PASS",
                "HTTPS root responds 200 directly; TLS certificate verified by Python's trust store.",
                {"url": root, "status": resp.status, "final_url": resp.final_url, "tls_verified": True, "elapsed_ms": resp.elapsed_ms},
            )
        else:
            msg = "HTTPS root check failed (status=%s, final=%s, error=%s)." % (resp.status, resp.final_url, resp.error)
            self.add_global("https_base", "HTTPS base URL", "FAIL", msg, {"url": root, "status": resp.status, "final_url": resp.final_url, "error": resp.error, "history": resp.history})
            self.add_finding("https_base", "FAIL", root, msg, {"status": resp.status, "final_url": resp.final_url, "error": resp.error, "history": resp.history})

        if self.scheme == "https":
            http_root = "http://" + self.netloc + "/"
            r = self.client.fetch(http_root)
            redirected_to_https = bool(r.history) and r.final_url.lower().startswith("https://") and r.status == 200
            ev = {"url": http_root, "status": r.status, "final_url": r.final_url, "history": r.history, "error": r.error}
            if redirected_to_https:
                self.add_global("https_http_redirect", "HTTP to HTTPS redirect", "PASS", "HTTP redirects to HTTPS and resolves with 200.", ev)
            else:
                msg = "HTTP endpoint does not cleanly redirect to HTTPS (status=%s, final=%s, error=%s)." % (r.status, r.final_url, r.error)
                self.add_global("https_http_redirect", "HTTP to HTTPS redirect", "FAIL", msg, ev)
                self.add_finding("https_http_redirect", "FAIL", http_root, msg, ev)
        else:
            self.add_global("https_http_redirect", "HTTP to HTTPS redirect", "SKIP", "Base URL is not HTTPS; redirect check skipped.", {})

        if hsts:
            m = re.search(r"max-age\s*=\s*(\d+)", hsts, re.IGNORECASE)
            max_age = int(m.group(1)) if m else 0
            if max_age >= 15552000:
                self.add_global("https_hsts", "HSTS header", "PASS", "HSTS present with max-age=%d." % max_age, {"header": hsts, "max_age": max_age, "url": root})
            else:
                msg = "HSTS present but max-age is short or missing (%s)." % hsts
                self.add_global("https_hsts", "HSTS header", "WARN", msg, {"header": hsts, "max_age": max_age, "url": root})
                self.add_finding("https_hsts", "WARN", root, msg, {"header": hsts, "max_age": max_age})
        else:
            msg = "Strict-Transport-Security header is missing on the HTTPS root."
            self.add_global("https_hsts", "HSTS header", "WARN", msg, {"url": root})
            self.add_finding("https_hsts", "WARN", root, msg, {"url": root})

    # -- robots.txt --------------------------------------------------------
    def check_robots(self) -> List[str]:
        robots_url = self.url("/robots.txt")
        resp = self.client.fetch(robots_url)
        sitemap_urls: List[str] = []
        if resp.status != 200:
            msg = "robots.txt returned HTTP %s%s." % (resp.status, (" (%s)" % resp.error) if resp.error else "")
            self.add_global("robots_txt", "robots.txt reachable", "FAIL", msg, {"url": robots_url, "status": resp.status, "error": resp.error, "history": resp.history})
            self.add_finding("robots_txt", "FAIL", robots_url, msg, {"status": resp.status, "error": resp.error})
            self.add_global("robots_sitemap_directive", "robots.txt Sitemap directive", "FAIL", "robots.txt unavailable; Sitemap directive cannot be verified.", {"url": robots_url})
            return sitemap_urls

        ctype = resp.headers.get("content-type", "")
        looks_html = "text/html" in ctype.lower() or resp.body.lstrip().lower().startswith(("<!doctype html", "<html"))
        if not resp.body.strip() or looks_html:
            msg = "robots.txt is empty or returns HTML instead of text."
            self.add_global("robots_txt", "robots.txt reachable", "FAIL", msg, {"url": robots_url, "status": resp.status, "content_type": ctype, "bytes": resp.body_bytes})
            self.add_finding("robots_txt", "FAIL", robots_url, msg, {"status": resp.status, "content_type": ctype})
        else:
            self.add_global(
                "robots_txt",
                "robots.txt reachable",
                "PASS",
                "robots.txt returns 200 with plain-text content (%d bytes)." % resp.body_bytes,
                {"url": robots_url, "status": resp.status, "content_type": ctype, "bytes": resp.body_bytes, "sha256": resp.sha256, "redirects": resp.history},
            )

        sitemap_urls = [m.group(1).strip() for m in re.finditer(r"(?im)^\s*sitemap\s*:\s*(\S+)\s*$", resp.body)]
        expected = self.url("/wp-sitemap.xml")
        ev = {"expected": expected, "found": sitemap_urls}
        if not sitemap_urls:
            msg = "robots.txt has no Sitemap: line."
            self.add_global("robots_sitemap_directive", "robots.txt Sitemap directive", "FAIL", msg, ev)
            self.add_finding("robots_sitemap_directive", "FAIL", robots_url, msg, ev)
        elif any(same_url(u, expected) for u in sitemap_urls):
            self.add_global("robots_sitemap_directive", "robots.txt Sitemap directive", "PASS", "robots.txt declares the HTTPS sitemap at %s." % expected, ev)
        else:
            msg = "robots.txt has Sitemap line(s), but none points to %s." % expected
            self.add_global("robots_sitemap_directive", "robots.txt Sitemap directive", "FAIL", msg, ev)
            self.add_finding("robots_sitemap_directive", "FAIL", robots_url, msg, ev)
        return sitemap_urls

    # -- sitemap -----------------------------------------------------------
    @staticmethod
    def _xml_local(tag: str) -> str:
        return tag.rsplit("}", 1)[-1].lower()

    def _extract_loc(self, elem: ET.Element) -> Optional[str]:
        for child in list(elem):
            if self._xml_local(child.tag) == "loc" and child.text:
                return child.text.strip()
        return None

    def collect_sitemap(self) -> Tuple[List[str], List[Dict[str, Any]], List[Dict[str, Any]]]:
        root_url = self.url("/wp-sitemap.xml")
        root_resp = self.client.fetch(root_url)
        sitemaps: List[Dict[str, Any]] = []
        page_urls: List[str] = []
        errors: List[Dict[str, Any]] = []
        visited: set = set()

        def walk(url: str, depth: int, prefetched: Optional[HttpResponse] = None) -> None:
            if url in visited:
                return
            visited.add(url)
            resp = prefetched if prefetched is not None else self.client.fetch(url)
            info: Dict[str, Any] = {"url": url, "depth": depth, "status": resp.status, "kind": None, "url_count": 0, "child_count": 0}
            sitemaps.append(info)
            if resp.status != 200:
                err = {"url": url, "kind": "sitemap_http_status", "status": resp.status, "message": "HTTP %s%s" % (resp.status, (" (%s)" % resp.error) if resp.error else "")}
                info["error"] = err["message"]
                errors.append(err)
                return
            try:
                root = ET.fromstring(resp.body)
            except ET.ParseError as exc:
                err = {"url": url, "kind": "sitemap_xml_invalid", "status": resp.status, "message": "XML parse error: %s" % exc}
                info["error"] = err["message"]
                errors.append(err)
                return
            kind = self._xml_local(root.tag)
            if kind not in ("sitemapindex", "urlset"):
                err = {"url": url, "kind": "sitemap_xml_unexpected_root", "status": resp.status, "message": "Unexpected root element <%s>" % kind}
                info["error"] = err["message"]
                errors.append(err)
                return
            info["kind"] = kind
            if kind == "sitemapindex":
                children = []
                for child in list(root):
                    if self._xml_local(child.tag) == "sitemap":
                        loc = self._extract_loc(child)
                        if loc:
                            children.append(loc)
                info["child_count"] = len(children)
                if not children:
                    err = {"url": url, "kind": "sitemap_empty_index", "status": resp.status, "message": "Sitemap index contains no <sitemap><loc> entries."}
                    info["error"] = err["message"]
                    errors.append(err)
                for child_url in children:
                    walk(child_url, depth + 1)
            else:
                count = 0
                for child in list(root):
                    if self._xml_local(child.tag) == "url":
                        loc = self._extract_loc(child)
                        if loc:
                            page_urls.append(loc)
                            count += 1
                info["url_count"] = count

        walk(root_url, 0, prefetched=root_resp)
        return page_urls, sitemaps, errors

    def discover_sitemap(self) -> List[str]:
        root_url = self.url("/wp-sitemap.xml")
        page_urls, sitemaps, errors = self.collect_sitemap()
        root_resp = self.client.fetch(root_url)
        root_info = sitemaps[0] if sitemaps else {"url": root_url, "status": root_resp.status}
        root_ok = (root_resp.status == 200 and root_info.get("kind") in ("sitemapindex", "urlset") and not errors)

        if page_urls or root_ok:
            self.add_global(
                "wp_sitemap",
                "wp-sitemap.xml reachable and valid XML",
                "PASS",
                "Sitemap root returns 200 and parses as <%s> (%d sub-sitemap(s), %d URL(s))." % (root_info.get("kind"), max(0, len(sitemaps) - 1), len(page_urls)),
                {"url": root_url, "status": root_resp.status, "kind": root_info.get("kind"), "sitemaps": sitemaps, "errors": errors},
            )
        else:
            root_err = next((e for e in errors if e["url"] == root_url), None)
            msg = "wp-sitemap.xml is not a valid reachable sitemap: %s" % (root_err["message"] if root_err else "status=%s error=%s" % (root_resp.status, root_resp.error))
            self.add_global(
                "wp_sitemap",
                "wp-sitemap.xml reachable and valid XML",
                "FAIL",
                msg,
                {"url": root_url, "status": root_resp.status, "error": root_resp.error, "history": root_resp.history},
            )
            self.add_finding("wp_sitemap", "FAIL", root_url, msg, {"status": root_resp.status, "error": root_resp.error, "history": root_resp.history})

        child_errors = [e for e in errors if e["url"] != root_url]
        child_count = max(0, len(sitemaps) - 1)
        if root_info.get("kind") == "urlset":
            self.add_global("sitemap_children", "Sub-sitemaps reachable", "PASS", "Root is a single urlset; no sub-sitemaps to check.", {"sitemaps": sitemaps})
        elif child_errors:
            self.add_global("sitemap_children", "Sub-sitemaps reachable", "FAIL", "%d sitemap error(s) in sub-sitemaps." % len(child_errors), {"errors": child_errors, "sitemaps": sitemaps})
            for err in child_errors:
                self.add_finding("sitemap_children", "FAIL", err["url"], "Sitemap error: %s" % err["message"], err)
        elif child_count:
            self.add_global("sitemap_children", "Sub-sitemaps reachable", "PASS", "All %d sub-sitemaps return 200 and parse as valid XML." % child_count, {"count": child_count, "sitemaps": sitemaps})
        elif not root_ok:
            self.add_global("sitemap_children", "Sub-sitemaps reachable", "SKIP", "Root sitemap unavailable.", {})
        else:
            self.add_global("sitemap_children", "Sub-sitemaps reachable", "WARN", "Sitemap index has no sub-sitemaps.", {"sitemaps": sitemaps})

        # De-duplicate page URLs while preserving order; report duplicates.
        unique: List[str] = []
        seen: set = set()
        dups: List[str] = []
        for u in page_urls:
            n = normalize_url(u)
            if n in seen:
                dups.append(u)
                continue
            seen.add(n)
            unique.append(u)
        if dups:
            self.add_global("sitemap_duplicates", "No duplicate sitemap URLs", "WARN", "%d duplicate sitemap URL(s) found." % len(dups), {"duplicates": dups})
            for u in dups:
                self.add_finding("sitemap_duplicates", "WARN", u, "URL is listed more than once in the sitemap.", {"count": 1})
        else:
            self.add_global("sitemap_duplicates", "No duplicate sitemap URLs", "PASS", "No duplicate URLs across sitemaps.", {"url_count": len(unique)})
        if len(unique) > self.max_urls:
            self.add_global("sitemap_limit", "Sitemap URL limit", "WARN", "Sitemap contains %d URLs; only the first %d are checked (--max-urls)." % (len(unique), self.max_urls), {"total": len(unique), "checked": self.max_urls})
            unique = unique[: self.max_urls]
        return unique

    def check_sitemap_uncategorized(self, page_urls: Sequence[str]) -> None:
        bad = [u for u in page_urls if is_uncategorized_url(u)]
        if not page_urls:
            self.add_global("sitemap_no_uncategorized", "No Uncategorized URLs in sitemap", "SKIP", "No sitemap page URLs available.", {})
            return
        if bad:
            msg = "%d Uncategorized archive URL(s) found in sitemap: %s" % (len(bad), ", ".join(bad))
            self.add_global("sitemap_no_uncategorized", "No Uncategorized URLs in sitemap", "FAIL", msg, {"urls": bad})
            for u in bad:
                self.add_finding(
                    "sitemap_uncategorized_url",
                    "FAIL",
                    u,
                    "Sitemap contains an Uncategorized category archive URL; exclude it from the sitemap and set it to noindex.",
                    {"path": urllib.parse.urlsplit(u).path, "reason": "Uncategorized taxonomy archive should not be advertised in the XML sitemap"},
                )
        else:
            self.add_global("sitemap_no_uncategorized", "No Uncategorized URLs in sitemap", "PASS", "No Uncategorized URLs found among %d sitemap URLs." % len(page_urls), {"checked": len(page_urls)})

    # -- llms.txt ----------------------------------------------------------
    def check_llms(self) -> None:
        for path, check_id, label in (("/llms.txt", "llms_txt", "/llms.txt reachable"), ("/llms-full.txt", "llms_full_txt", "/llms-full.txt reachable")):
            url = self.url(path)
            resp = self.client.fetch(url)
            ctype = resp.headers.get("content-type", "")
            html_like = "text/html" in ctype.lower() or resp.body.lstrip().lower().startswith(("<!doctype html", "<html"))
            first_line = next((line.strip() for line in resp.body.splitlines() if line.strip()), "")
            ev = {"url": url, "status": resp.status, "content_type": ctype, "bytes": resp.body_bytes, "sha256": resp.sha256, "first_line": first_line[:160], "redirects": resp.history, "error": resp.error}
            if resp.status != 200:
                msg = "%s returned HTTP %s%s." % (path, resp.status, (" (%s)" % resp.error) if resp.error else "")
                self.add_global(check_id, label, "FAIL", msg, ev)
                self.add_finding(check_id, "FAIL", url, msg, ev)
            elif not resp.body.strip() or html_like:
                msg = "%s is reachable but empty or returns HTML rather than LLM-readable text." % path
                self.add_global(check_id, label, "FAIL", msg, ev)
                self.add_finding(check_id, "FAIL", url, msg, ev)
            else:
                self.add_global(check_id, label, "PASS", "%s returns 200 with %d bytes of text." % (path, resp.body_bytes), ev)
                if resp.history:
                    self.add_finding("redirects", "WARN", url, "%s redirects before returning 200." % path, {"history": resp.history, "final_url": resp.final_url})

    # -- page checks -------------------------------------------------------
    def _base_page_record(self, url: str, special: bool = False) -> Tuple[Dict[str, Any], PageDoc]:
        doc = self.get_doc(url)
        resp = doc.response
        record: Dict[str, Any] = {
            "url": url,
            "special": special,
            "http_status": resp.status,
            "final_url": resp.final_url,
            "redirects": resp.history,
            "content_type": resp.headers.get("content-type", ""),
            "bytes": resp.body_bytes,
            "error": resp.error,
            "html_lang": doc.html_lang,
            "title": doc.parser.title[:240],
            "checks": {},
        }
        # 1) HTTP status: sitemap URLs should answer 200 directly (no redirect).
        if resp.status == 200 and not resp.history and not resp.error:
            chk = {"status": "PASS", "message": "HTTP 200 directly.", "evidence": {"status": resp.status, "final_url": resp.final_url, "elapsed_ms": resp.elapsed_ms}}
        elif resp.status == 200 and resp.history:
            redir = ", ".join("%s %s" % (h["status"], h["to"]) for h in resp.history)
            msg = "URL redirects instead of returning 200 directly (%s); list the final URL in the sitemap." % redir
            chk = {"status": "FAIL", "message": msg, "evidence": {"status": resp.status, "redirects": resp.history, "final_url": resp.final_url}}
        else:
            msg = "URL returned HTTP %s%s." % (resp.status, (" (%s)" % resp.error) if resp.error else "")
            chk = {"status": "FAIL", "message": msg, "evidence": {"status": resp.status, "error": resp.error, "redirects": resp.history, "final_url": resp.final_url}}
        record["checks"]["http_status"] = chk

        if resp.status != 200:
            unreachable = {"status": "SKIP", "message": "Skipped because the page did not return HTTP 200.", "evidence": {"status": resp.status}}
            for key in ("h1", "meta_description", "canonical", "jsonld", "hreflang"):
                record["checks"][key] = dict(unreachable)
            return record, doc

        p = doc.parser
        # 2) H1
        h1c = len(p.h1_texts)
        if h1c == 1 and p.h1_texts[0].strip():
            chk = {"status": "PASS", "message": "Exactly one H1.", "evidence": {"count": h1c, "texts": p.h1_texts}}
        elif h1c == 1:
            chk = {"status": "FAIL", "message": "The only H1 is empty.", "evidence": {"count": h1c, "texts": p.h1_texts}}
        else:
            chk = {"status": "FAIL", "message": "Expected exactly one H1, found %d." % h1c, "evidence": {"count": h1c, "texts": p.h1_texts}}
        record["checks"]["h1"] = chk

        # 3) Meta description
        descs = [d.strip() for d in p.meta_descriptions]
        if len(descs) == 0:
            chk = {"status": "FAIL", "message": "Missing meta description.", "evidence": {"count": 0}}
        elif len(descs) > 1:
            chk = {"status": "FAIL", "message": "Multiple meta descriptions (%d)." % len(descs), "evidence": {"count": len(descs), "values": [d[:160] for d in descs]}}
        elif not descs[0]:
            chk = {"status": "FAIL", "message": "Meta description is empty.", "evidence": {"count": 1}}
        else:
            chk = {"status": "PASS", "message": "Meta description present (%d characters)." % len(descs[0]), "evidence": {"count": 1, "length": len(descs[0])}}
        record["checks"]["meta_description"] = chk

        # 4) Canonical
        can = classify_canonical(url, self.base, p.canonicals)
        # If canonical points to another same-host page, report its HTTP status.
        if can["status"] == "FAIL" and can.get("evidence", {}).get("resolved"):
            target = can["evidence"]["resolved"]
            if urllib.parse.urlsplit(target).hostname and (urllib.parse.urlsplit(target).hostname or "").lower() == self.host:
                tdoc = self.get_doc(target)
                can["evidence"]["target_http_status"] = tdoc.response.status
                can["evidence"]["target_final_url"] = tdoc.response.final_url
                can["evidence"]["target_redirects"] = tdoc.response.history
        record["checks"]["canonical"] = can

        # 5) JSON-LD
        jl = validate_jsonld_blocks(p.jsonld_blocks, p.html_lang)
        record["checks"]["jsonld"] = {"status": jl["status"], "message": jl["message"], "evidence": jl["evidence"]}

        # 6) hreflang
        record["checks"]["hreflang"] = self._check_hreflang(url, doc)
        return record, doc

    def _check_hreflang(self, page_url: str, doc: PageDoc) -> Dict[str, Any]:
        entries = doc.parser.hreflangs
        if not entries:
            return {"status": "SKIP", "message": "No hreflang links present (not required on this page).", "evidence": {"entries": 0}}

        issues: List[Dict[str, Any]] = []
        warnings: List[str] = []
        normalized: List[Dict[str, str]] = []
        by_code: Dict[str, str] = {}

        for raw in entries:
            code = (raw.get("hreflang") or "").strip()
            href = (raw.get("href") or "").strip()
            if not code:
                issues.append({"check": "hreflang_structure", "message": "hreflang link with empty language code.", "target": href})
                continue
            key = code.lower()
            if key != "x-default" and not BCP47_RE.match(code):
                issues.append({"check": "hreflang_structure", "message": "Invalid hreflang code %r." % code, "target": href})
            if not href:
                issues.append({"check": "hreflang_structure", "message": "hreflang %s has an empty href." % code, "target": href})
                continue
            resolved = urllib.parse.urljoin(doc.base_url, href)
            if not is_http_url(resolved):
                issues.append({"check": "hreflang_target", "message": "hreflang %s target is not an absolute HTTP(S) URL: %r" % (code, href), "target": resolved})
                continue
            if key in by_code:
                issues.append({"check": "hreflang_structure", "message": "Duplicate hreflang code %s." % code, "target": resolved})
            by_code[key] = resolved
            normalized.append({"hreflang": code, "url": resolved})

        if normalized and not any(e["hreflang"].lower() == "x-default" for e in normalized):
            warnings.append("No x-default hreflang entry.")
        self_entries = [e for e in normalized if e["hreflang"].lower() != "x-default" and same_url(e["url"], page_url)]
        if normalized and not self_entries:
            issues.append({"check": "hreflang_structure", "message": "hreflang cluster has no language-specific self-reference to %s." % page_url, "target": page_url})

        source_is_list = is_generic_list_url(page_url)
        generic_targets: List[Dict[str, str]] = []
        target_issues: List[Dict[str, str]] = []
        lang_issues: List[Dict[str, str]] = []
        target_canon_issues: List[Dict[str, str]] = []
        reciprocal_issues: List[Dict[str, str]] = []

        for entry in normalized:
            code = entry["hreflang"]
            target = entry["url"]
            is_xdefault = code.lower() == "x-default"
            target_doc = self.get_doc(target)
            tresp = target_doc.response

            if tresp.status != 200:
                target_issues.append({"hreflang": code, "target": target, "reason": "HTTP %s%s" % (tresp.status, (" (%s)" % tresp.error) if tresp.error else "")})
                continue
            if tresp.history:
                target_issues.append({"hreflang": code, "target": target, "reason": "redirects before HTTP 200 (%s)" % ", ".join(str(h["status"]) for h in tresp.history)})

            generic = (not source_is_list) and is_generic_list_url(target)
            if generic:
                generic_targets.append({"hreflang": code, "target": target, "reason": "generic news/category list path, not a translated article"})
            elif not is_xdefault and not same_url(target, page_url):
                # Reciprocity only for non-generic targets: generic targets are already reported.
                back_links = [
                    urllib.parse.urljoin(target_doc.base_url, e.get("href", ""))
                    for e in target_doc.parser.hreflangs
                    if e.get("href")
                ]
                if not any(same_url(u, page_url) for u in back_links):
                    reciprocal_issues.append({"hreflang": code, "target": target, "reason": "target does not link back to %s" % page_url})

            if not is_xdefault and not generic:
                tlang = target_doc.html_lang or ""
                if not tlang:
                    lang_issues.append({"hreflang": code, "target": target, "html_lang": tlang, "reason": "target page has no html lang attribute"})
                elif not lang_matches(code, tlang):
                    lang_issues.append({"hreflang": code, "target": target, "html_lang": tlang, "reason": "html lang %r does not match hreflang %r" % (tlang, code)})

            tcan = classify_canonical(target, self.base, target_doc.parser.canonicals)
            if tcan["status"] == "FAIL":
                target_canon_issues.append({"hreflang": code, "target": target, "reason": tcan["message"]})

        # Aggregate into named findings, one per issue class per page.
        def emit(check: str, status: str, message: str, evidence: Dict[str, Any]) -> None:
            self.add_finding(check, status, page_url, message, evidence)
            issues.append({"check": check, "message": message, "status": status, "evidence": evidence})

        if generic_targets:
            pairs = ", ".join("%s -> %s" % (x["hreflang"], urllib.parse.urlsplit(x["target"]).path) for x in generic_targets)
            emit(
                "hreflang_generic_list",
                "FAIL",
                "%d hreflang target(s) point to generic news/category lists instead of real translations: %s." % (len(generic_targets), pairs),
                {"bad_targets": generic_targets, "source_is_list": source_is_list},
            )
        if target_issues:
            emit(
                "hreflang_target_unreachable",
                "FAIL",
                "hreflang target problem(s): " + "; ".join("%s -> %s (%s)" % (x["hreflang"], x["target"], x["reason"]) for x in target_issues[:6]),
                {"targets": target_issues},
            )
        if lang_issues:
            emit(
                "hreflang_language_mismatch",
                "FAIL",
                "hreflang/html lang mismatch: " + "; ".join("%s -> %s (html lang %r)" % (x["hreflang"], x["target"], x["html_lang"]) for x in lang_issues[:6]),
                {"targets": lang_issues},
            )
        if target_canon_issues:
            emit(
                "hreflang_target_canonical",
                "FAIL",
                "hreflang target canonical problem(s): " + "; ".join("%s -> %s" % (x["hreflang"], x["reason"]) for x in target_canon_issues[:6]),
                {"targets": target_canon_issues},
            )
        if reciprocal_issues:
            emit(
                "hreflang_not_reciprocal",
                "FAIL",
                "hreflang reciprocity missing for: " + "; ".join("%s -> %s" % (x["hreflang"], x["target"]) for x in reciprocal_issues[:6]),
                {"targets": reciprocal_issues},
            )
        struct_issues = [x for x in issues if x.get("check") == "hreflang_structure"]
        if struct_issues:
            emit(
                "hreflang_structure",
                "FAIL",
                "hreflang structure issue(s): " + "; ".join(x["message"] for x in struct_issues[:6]),
                {"issues": struct_issues},
            )
        if warnings and not generic_targets and not target_issues and not lang_issues and not target_canon_issues and not reciprocal_issues and not struct_issues:
            emit("hreflang_structure", "WARN", "; ".join(warnings), {"warnings": warnings})

        status = self.worst([x.get("status", "FAIL") for x in issues]) if issues else "PASS"
        if status == "PASS":
            msg = "All %d hreflang target(s) are reachable, real translations with matching html lang, canonical targets, and reciprocal links." % len(normalized)
        else:
            msg = "%d hreflang entry(ies); issues: %s" % (len(normalized), ", ".join(sorted({x.get("check", "hreflang") for x in issues})))
        return {
            "status": status,
            "message": msg,
            "evidence": {
                "entries": len(normalized),
                "has_x_default": any(e["hreflang"].lower() == "x-default" for e in normalized),
                "generic_targets": len(generic_targets),
                "issue_types": sorted({x.get("check", "hreflang") for x in issues}),
            },
        }

    # -- run ---------------------------------------------------------------
    def run(self) -> Dict[str, Any]:
        started = _utc_now()
        self.check_https()
        self.check_robots()
        sitemap_pages = self.discover_sitemap()
        self._sitemap_page_urls = list(sitemap_pages)
        self.check_llms()

        apt_url = self.url("/apt/")
        apt_in_sitemap = any(same_url(u, apt_url) for u in sitemap_pages)
        # Fetch sitemap pages concurrently, then evaluate in sitemap order.
        def warm(url: str) -> None:
            self.get_doc(url)

        with concurrent.futures.ThreadPoolExecutor(max_workers=self.workers) as pool:
            list(pool.map(warm, sitemap_pages))
        self.get_doc(apt_url)

        # Base page records. /apt/ is normally part of the sitemap already; in
        # that case mark the existing record as special instead of adding a
        # duplicate page record.
        for u in sitemap_pages:
            is_apt = same_url(u, apt_url)
            record, _ = self._base_page_record(u, special=is_apt)
            self.pages.append(record)
        if not apt_in_sitemap:
            apt_record, _ = self._base_page_record(apt_url, special=True)
            self.pages.append(apt_record)
        else:
            apt_record = next(r for r in self.pages if same_url(r["url"], apt_url))
        self._apt_checked = True

        # Convert page check results into findings.
        for record in self.pages:
            u = record["url"]
            checks = record["checks"]
            special = record["special"]
            status_chk = checks["http_status"]
            if status_chk["status"] != "PASS":
                self.add_finding("page_http_status", status_chk["status"], u, status_chk["message"], status_chk.get("evidence"))

            if checks["h1"]["status"] != "PASS":
                self.add_finding("h1", checks["h1"]["status"], u, checks["h1"]["message"], checks["h1"].get("evidence"))
            if checks["meta_description"]["status"] != "PASS":
                self.add_finding("meta_description", checks["meta_description"]["status"], u, checks["meta_description"]["message"], checks["meta_description"].get("evidence"))
            if checks["canonical"]["status"] != "PASS":
                check_id = "apt_canonical" if special else "canonical"
                self.add_finding(check_id, checks["canonical"]["status"], u, checks["canonical"]["message"], checks["canonical"].get("evidence"))
            if checks["jsonld"]["status"] != "PASS":
                check_id = "apt_jsonld" if special else "jsonld"
                self.add_finding(check_id, checks["jsonld"]["status"], u, checks["jsonld"]["message"], checks["jsonld"].get("evidence"))
            # hreflang findings already emitted inside _check_hreflang.

        # Sitemap URL 200 aggregation (includes /apt/ when it is listed in the sitemap).
        sitemap_norm = {normalize_url(u) for u in self._sitemap_page_urls}
        sitemap_records = [r for r in self.pages if normalize_url(r["url"]) in sitemap_norm]
        total = len(sitemap_records)
        bad_status = [r for r in sitemap_records if r["checks"]["http_status"]["status"] == "FAIL"]
        if total == 0:
            self.add_global("sitemap_urls_200", "All sitemap URLs return 200", "SKIP", "No sitemap URLs discovered; see wp_sitemap.", {})
        elif bad_status:
            self.add_global(
                "sitemap_urls_200",
                "All sitemap URLs return 200",
                "FAIL",
                "%d of %d sitemap URL(s) do not return HTTP 200 directly." % (len(bad_status), total),
                {"total": total, "failing": [r["url"] for r in bad_status]},
            )
        else:
            self.add_global("sitemap_urls_200", "All sitemap URLs return 200", "PASS", "All %d sitemap URLs return HTTP 200 directly." % total, {"total": total})

        self.check_sitemap_uncategorized(sitemap_pages)

        def aggregate(check_id: str, title: str, records: Sequence[Dict[str, Any]], key: str, empty_msg: str) -> str:
            statuses = [r["checks"][key]["status"] for r in records]
            status = self.worst(statuses) if statuses else "SKIP"
            failed = [r["url"] for r in records if r["checks"][key]["status"] == "FAIL"]
            warned = [r["url"] for r in records if r["checks"][key]["status"] == "WARN"]
            skipped = [r["url"] for r in records if r["checks"][key]["status"] == "SKIP"]
            if not records:
                msg = empty_msg
            elif status == "PASS":
                msg = "All %d checked page(s) pass." % len(records)
            else:
                parts = []
                if failed:
                    parts.append("%d fail" % len(failed))
                if warned:
                    parts.append("%d warn" % len(warned))
                if skipped:
                    parts.append("%d skipped" % len(skipped))
                msg = "%d checked page(s): %s." % (len(records), ", ".join(parts))
            self.add_global(check_id, title, status, msg, {"checked": len(records), "failed_urls": failed, "warned_urls": warned, "skipped_urls": skipped})
            return status

        aggregate("page_h1_exactly_one", "Exactly one H1 per sitemap page", sitemap_records, "h1", "No sitemap pages checked.")
        aggregate("page_meta_description", "Meta description on sitemap pages", sitemap_records, "meta_description", "No sitemap pages checked.")
        aggregate("page_canonical_self", "Self-referencing canonical on sitemap pages", sitemap_records, "canonical", "No sitemap pages checked.")
        aggregate("page_jsonld_valid", "Valid JSON-LD on sitemap pages", sitemap_records, "jsonld", "No sitemap pages checked.")

        hreflang_records = [r for r in sitemap_records if r["checks"]["hreflang"]["status"] != "SKIP"]
        aggregate("page_hreflang", "Reachable, real-translation hreflang targets", hreflang_records, "hreflang", "No sitemap pages with hreflang.")

        # /apt/ explicit checks
        apt_checks = apt_record["checks"]
        if apt_checks["http_status"]["status"] != "PASS":
            msg = "APT page not reachable with HTTP 200: " + apt_checks["http_status"]["message"]
            self.add_global("apt_canonical", "/apt/ self-referencing canonical", "FAIL", msg, apt_checks["http_status"].get("evidence"))
            self.add_global("apt_jsonld", "/apt/ valid JSON-LD", "FAIL", msg, apt_checks["http_status"].get("evidence"))
        else:
            self.add_global("apt_canonical", "/apt/ self-referencing canonical", apt_checks["canonical"]["status"], apt_checks["canonical"]["message"], apt_checks["canonical"].get("evidence"))
            self.add_global("apt_jsonld", "/apt/ valid JSON-LD", apt_checks["jsonld"]["status"], apt_checks["jsonld"]["message"], apt_checks["jsonld"].get("evidence"))

        # Duplicate meta descriptions (soft quality warning)
        meta_map: Dict[str, List[str]] = {}
        for r in self.pages:
            if r["checks"]["meta_description"]["status"] == "PASS":
                doc = self.get_doc(r["url"])
                desc = " ".join((doc.parser.meta_descriptions[0] if doc.parser.meta_descriptions else "").split())
                if desc:
                    meta_map.setdefault(desc, []).append(r["url"])
        dup_groups = [urls for urls in meta_map.values() if len(urls) > 1]
        if dup_groups:
            flat = [u for g in dup_groups for u in g]
            self.add_global("meta_description_unique", "Meta descriptions are not duplicated", "WARN", "%d page(s) share duplicate meta descriptions." % len(flat), {"duplicate_urls": flat, "groups": dup_groups})
            for g in dup_groups:
                for u in g:
                    self.add_finding("meta_description_duplicate", "WARN", u, "Meta description is identical to another page.", {"duplicate_group": g})
        else:
            self.add_global("meta_description_unique", "Meta descriptions are not duplicated", "PASS", "All %d checked meta descriptions are unique." % sum(len(v) for v in meta_map.values()), {"unique_descriptions": len(meta_map)})

        return self.build_result(started)

    def build_result(self, started: str) -> Dict[str, Any]:
        global_counts = {s: 0 for s in ("PASS", "WARN", "FAIL", "SKIP")}
        for c in self.global_checks:
            global_counts[c["status"]] = global_counts.get(c["status"], 0) + 1
        page_counts = {s: 0 for s in ("PASS", "WARN", "FAIL", "SKIP")}
        for page in self.pages:
            for chk in page["checks"].values():
                page_counts[chk["status"]] = page_counts.get(chk["status"], 0) + 1
        finding_counts = {s: 0 for s in ("WARN", "FAIL")}
        for f in self.findings:
            finding_counts[f["status"]] = finding_counts.get(f["status"], 0) + 1
        overall = "FAIL" if finding_counts["FAIL"] else ("WARN" if finding_counts["WARN"] else "PASS")
        return {
            "meta": {
                "tool": "seo_check.py",
                "version": VERSION,
                "base_url": self.base,
                "started_at_utc": started,
                "finished_at_utc": _utc_now(),
                "user_agent": USER_AGENT,
                "read_only": True,
            },
            "summary": {
                "overall": overall,
                "findings": {"fail": finding_counts["FAIL"], "warn": finding_counts["WARN"], "total": len(self.findings)},
                "global_checks": {"pass": global_counts["PASS"], "warn": global_counts["WARN"], "fail": global_counts["FAIL"], "skip": global_counts["SKIP"], "total": len(self.global_checks)},
                "page_checks": {"pass": page_counts["PASS"], "warn": page_counts["WARN"], "fail": page_counts["FAIL"], "skip": page_counts["SKIP"], "total": sum(page_counts.values())},
                "sitemap_urls_checked": len(self._sitemap_page_urls),
                "special_pages_checked": 1 if self._apt_checked else 0,
            },
            "checks": self.global_checks,
            "pages": self.pages,
            "findings": self.findings,
        }


# ---------------------------------------------------------------------------
# Markdown rendering
# ---------------------------------------------------------------------------
def _md_escape(text: Any) -> str:
    return str(text).replace("|", "\\|").replace("\n", " ")


def _short_json(value: Any, limit: int = 240) -> str:
    if value is None or value == {} or value == []:
        return ""
    s = json.dumps(value, ensure_ascii=False, sort_keys=True)
    return s if len(s) <= limit else s[: limit - 1] + "..."


def render_markdown(result: Dict[str, Any]) -> str:
    meta = result["meta"]
    summary = result["summary"]
    lines: List[str] = []
    lines.append("# CorBian automated SEO & consistency audit")
    lines.append("")
    lines.append("- **Base URL:** %s" % meta["base_url"])
    lines.append("- **Run (UTC):** %s -> %s" % (meta["started_at_utc"], meta["finished_at_utc"]))
    lines.append("- **Tool:** `%s` v%s (stdlib only, read-only)" % (meta["tool"], meta["version"]))
    lines.append("- **Overall:** **%s**" % summary["overall"])
    lines.append("- **Findings:** %d FAIL, %d WARN" % (summary["findings"]["fail"], summary["findings"]["warn"]))
    lines.append("- **Sitemap URLs checked:** %d; explicit `/apt/` special check: %s" % (summary["sitemap_urls_checked"], "yes" if summary["special_pages_checked"] else "no"))
    lines.append("")
    lines.append("## Summary")
    lines.append("")
    lines.append("| Area | PASS | WARN | FAIL | SKIP | Total |")
    lines.append("| --- | ---: | ---: | ---: | ---: | ---: |")
    for label, key in (("Global checks", "global_checks"), ("Page checks", "page_checks")):
        d = summary[key]
        lines.append("| %s | %d | %d | %d | %d | %d |" % (label, d["pass"], d["warn"], d["fail"], d["skip"], d["total"]))
    lines.append("")
    lines.append("## Global checks")
    lines.append("")
    lines.append("| Check | Status | Result | Evidence (short) |")
    lines.append("| --- | --- | --- | --- |")
    for c in result["checks"]:
        lines.append("| `%s` - %s | **%s** | %s | %s |" % (_md_escape(c["id"]), _md_escape(c["title"]), c["status"], _md_escape(c["message"]), _md_escape(_short_json(c.get("evidence"), 180))))
    lines.append("")
    lines.append("## Page overview")
    lines.append("")
    lines.append("| URL | HTTP | H1 | Meta | Canonical | JSON-LD | hreflang |")
    lines.append("| --- | --- | --- | --- | --- | --- | --- |")
    for p in result["pages"]:
        c = p["checks"]
        label = p["url"].replace(meta["base_url"].rstrip("/"), "") or "/"
        if p.get("special"):
            label = label + " *(special)*"
        lines.append(
            "| [%s](%s) | %s (%s) | %s | %s | %s | %s | %s |"
            % (
                _md_escape(label),
                p["url"],
                c["http_status"]["status"],
                p.get("http_status"),
                c["h1"]["status"],
                c["meta_description"]["status"],
                c["canonical"]["status"],
                c["jsonld"]["status"],
                c["hreflang"]["status"],
            )
        )
    lines.append("")
    lines.append("## Findings")
    lines.append("")
    if not result["findings"]:
        lines.append("No findings.")
    for status in ("FAIL", "WARN"):
        group = [f for f in result["findings"] if f["status"] == status]
        if not group:
            continue
        lines.append("### %s (%d)" % (status, len(group)))
        lines.append("")
        for f in group:
            lines.append("- **`%s`** - <%s>" % (f["check"], f["url"]))
            lines.append("  - %s" % _md_escape(f["message"]))
            ev = _short_json(f.get("evidence"), 1200)
            if ev:
                lines.append("  - Evidence: `%s`" % ev.replace("`", "'"))
        lines.append("")
    lines.append("## Interpretation notes")
    lines.append("")
    lines.append("- A sitemap page passes `http_status` only if it returns HTTP 200 directly; redirecting sitemap entries fail this check so the final URL can be listed instead.")
    lines.append("- Canonical checks are strict self-reference checks. Wrong canonicals are classified as homepage, cross-language, external, or other-page mismatches.")
    lines.append("- hreflang is optional when absent. When present, language codes must be valid, there must be a language-specific self-reference, targets must return 200 without redirects, target `html lang` must match the hreflang code, target canonicals must be self-referencing, and non-generic targets must link back. Article pages must not point hreflang at generic news/category lists; those are flagged as not real translations, while hreflang between translated news landing pages is allowed.")
    lines.append("- JSON-LD validity covers JSON syntax, schema.org `@context`, at least one typed node per block, duplicate/invalid `@type`, malformed HTTP URL fields, and unrendered template placeholders. It is a structural/SEO gate, not a full Schema.org validator.")
    lines.append("- `/llms.txt`, `/llms-full.txt` and `/apt/` are checked explicitly even though `/apt/` is not a sitemap page; `/apt/` must have a self-referencing canonical and valid JSON-LD.")
    lines.append("")
    return "\n".join(lines)


# ---------------------------------------------------------------------------
# Self-test
# ---------------------------------------------------------------------------
def run_self_test() -> int:
    failures: List[str] = []
    passes: List[str] = []

    def check(name: str, condition: bool, detail: str = "") -> None:
        if condition:
            passes.append(name)
            print("PASS  %s" % name)
        else:
            failures.append(name)
            print("FAIL  %s %s" % (name, detail))

    fixture = """<!doctype html><html lang="de-DE"><head>
      <title> Test  Title </title>
      <base href="https://example.org/de/">
      <meta name="description" content="First">
      <meta name="description" content="Second">
      <link rel="canonical" href="/wrong/">
      <link rel="alternate" hreflang="de-DE" href="https://example.org/de/page/">
      <link rel="alternate" hreflang="fr-FR" href="/fr/news/">
      <link rel="alternate" hreflang="de-DE" href="https://example.org/de/duplicate/">
      <script type="application/ld+json">{"@context":"https://schema.org","@graph":[{"@type":"WebPage","url":"https://example.org/de/page/"}]}</script>
      <script type="application/ld+json">{"@context":"https://schema.org","@type":"Thing","url":"{{placeholder}}"}</script>
    </head><body>
      <template><h1>Template H1 must be ignored</h1></template>
      <h1>First <span>H1</span></h1><h1>Second H1</h1>
      <a href="https://example.org/de/news/">news</a>
    </body></html>"""
    doc = parse_html_doc("https://example.org/de/page/", HttpResponse("https://example.org/de/page/", 200, "https://example.org/de/page/", {"content-type": "text/html; charset=utf-8"}, fixture, len(fixture.encode()), "0", [], 1))
    p = doc.parser
    check("html lang parsed", p.html_lang == "de-DE", str(p.html_lang))
    check("title whitespace collapsed", p.title == "Test Title", repr(p.title))
    check("exactly two H1, template ignored", p.h1_texts == ["First H1", "Second H1"], str(p.h1_texts))
    check("two meta descriptions parsed", len(p.meta_descriptions) == 2, str(p.meta_descriptions))
    check("base href resolves relative canonical", urllib.parse.urljoin(doc.base_url, p.canonicals[0]) == "https://example.org/wrong/", p.canonicals[0])
    check("three hreflang entries parsed", len(p.hreflangs) == 3, str(p.hreflangs))
    check("two JSON-LD blocks parsed", len(p.jsonld_blocks) == 2, str(len(p.jsonld_blocks)))

    can = classify_canonical("https://example.org/de/page/", "https://example.org", ["https://example.org/de/page"])
    check("self canonical (slash-insensitive) passes", can["status"] == "PASS", str(can))
    can = classify_canonical("https://example.org/de/page/", "https://example.org", [])
    check("missing canonical fails", can["status"] == "FAIL" and "Missing" in can["message"], str(can))
    can = classify_canonical("https://example.org/de/page/", "https://example.org", ["https://example.org/de/page/", "https://example.org/de/other/"])
    check("multiple canonicals fail", can["status"] == "FAIL" and "Multiple" in can["message"], str(can))
    can = classify_canonical("https://corbian.corcor.org/category/uncategorized/", "https://corbian.corcor.org", ["https://corbian.corcor.org/"])
    check("canonical to homepage classified", can["status"] == "FAIL" and can["evidence"].get("kind") == "points_to_homepage", str(can))
    can = classify_canonical("https://example.org/de/page/", "https://example.org", ["https://example.org/fr/page/"])
    check("cross-language canonical classified", can["status"] == "FAIL" and can["evidence"].get("kind") == "cross_language", str(can))
    can = classify_canonical("https://example.org/de/page/", "https://example.org", ["https://other.example/page/"])
    check("external canonical classified", can["status"] == "FAIL" and can["evidence"].get("kind") == "external_host", str(can))

    check("generic /fr/news/ detected", is_generic_list_url("https://corbian.corcor.org/fr/news/") is True)
    check("generic /news/ detected", is_generic_list_url("https://corbian.corcor.org/news/") is True)
    check("generic category detected", is_generic_list_url("https://corbian.corcor.org/category/uncategorized/") is True)
    check("generic ?s= search detected", is_generic_list_url("https://corbian.corcor.org/?s=debian") is True)
    check("translated article not generic", is_generic_list_url("https://corbian.corcor.org/fr/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s-fr/") is False)
    check("home not generic", is_generic_list_url("https://corbian.corcor.org/de/") is False)
    check("uncategorized URL detected", is_uncategorized_url("https://corbian.corcor.org/category/uncategorized/") is True)
    check("article with uncategorized-like slug not flagged", is_uncategorized_url("https://corbian.corcor.org/uncategorized-notes/") is False)

    check("lang de-DE vs html de-DE", lang_matches("de-DE", "de-DE") is True)
    check("lang de vs html de-DE", lang_matches("de", "de-DE") is True)
    check("lang en-US vs html de-DE", lang_matches("en-US", "de-DE") is False)

    jl = validate_jsonld_blocks(['{"@context":"https://schema.org","@graph":[{"@type":"WebPage","url":"https://example.org/"}]}'], "en-US")
    check("valid JSON-LD graph passes", jl["status"] == "PASS" and jl["types"] == ["WebPage"], str(jl))
    jl = validate_jsonld_blocks(['{"@context":"https://schema.org","@type":"WebPage"}'], "en-US")
    check("minimal valid JSON-LD object passes", jl["status"] == "PASS", str(jl))
    jl = validate_jsonld_blocks([], "en-US")
    check("missing JSON-LD fails", jl["status"] == "FAIL", str(jl))
    jl = validate_jsonld_blocks(['{"@context":"https://schema.org"'], "en-US")
    check("broken JSON-LD fails", jl["status"] == "FAIL" and "invalid JSON" in jl["message"], str(jl))
    jl = validate_jsonld_blocks(['{"@context":"https://schema.org","@type":"Thing","url":"{{placeholder}}"}'], "en-US")
    check("placeholder JSON-LD fails", jl["status"] == "FAIL" and "placeholder" in jl["message"], str(jl))
    jl = validate_jsonld_blocks(['{"@type":"Thing"}'], "en-US")
    check("missing @context fails", jl["status"] == "FAIL" and "@context" in jl["message"], str(jl))

    http_resp = HttpResponse("https://example.org/", 200, "https://example.org/", {"content-type": "text/html"}, "<html></html>", 13, "0", [], 1)
    check("HttpResponse fields usable", http_resp.status == 200 and http_resp.final_url == "https://example.org/")
    check("normalize URL strips fragment/default port/trailing slash", normalize_url("HTTPS://Example.org:443/foo/#x") == "https://example.org/foo", normalize_url("HTTPS://Example.org:443/foo/#x"))

    print("\nSelf-test: %d passed, %d failed" % (len(passes), len(failures)))
    return 1 if failures else 0


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------
def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="CorBian automated SEO and consistency check (read-only).")
    parser.add_argument("--base-url", default=DEFAULT_BASE, help="Site base URL (default: %(default)s)")
    parser.add_argument("--timeout", type=float, default=30.0, help="HTTP timeout in seconds (default: 30)")
    parser.add_argument("--workers", type=int, default=8, help="Concurrent page fetches (default: 8)")
    parser.add_argument("--max-urls", type=int, default=500, help="Maximum sitemap URLs to check (default: 500)")
    parser.add_argument("--json-out", help="Write JSON report to this path")
    parser.add_argument("--md-out", help="Write Markdown report to this path")
    parser.add_argument("--self-test", action="store_true", help="Run embedded unit tests and exit")
    parser.add_argument("--quiet", action="store_true", help="Only print the output paths and overall status")
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    auditor = SeoAuditor(args.base_url, timeout=args.timeout, workers=args.workers, max_urls=args.max_urls)
    result = auditor.run()
    payload = json.dumps(result, ensure_ascii=False, indent=2) + "\n"
    md = render_markdown(result)
    if args.json_out:
        out = Path(args.json_out)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(payload, encoding="utf-8")
    if args.md_out:
        out = Path(args.md_out)
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(md, encoding="utf-8")
    s = result["summary"]
    if not args.quiet:
        print("Overall: %s | findings: %d FAIL, %d WARN | sitemap URLs: %d | special pages: %d" % (
            s["overall"], s["findings"]["fail"], s["findings"]["warn"], s["sitemap_urls_checked"], s["special_pages_checked"]))
        for c in result["checks"]:
            if c["status"] != "PASS":
                print("  %-32s %-4s %s" % (c["id"], c["status"], c["message"]))
        print("\nFindings:")
        for f in result["findings"]:
            print("  [%s] %s %s: %s" % (f["status"], f["check"], f["url"], f["message"]))
    else:
        print("Overall: %s | findings: %d FAIL, %d WARN" % (s["overall"], s["findings"]["fail"], s["findings"]["warn"]))
    if args.json_out:
        print("JSON: %s" % args.json_out)
    if args.md_out:
        print("MD:   %s" % args.md_out)
    return 1 if s["overall"] == "FAIL" else 0


if __name__ == "__main__":
    sys.exit(main())
