# CorBian News Publication Checklist

Binding editorial rule for every CorBian news item on corbian.corcor.org:

1. **Own thematic title image before publishing.** Every new CorBian news item gets its own new, high-quality thematic title image with the CorBian penguin logo and an appealing background. Show a concrete idea from the article in an easily recognisable scene (contrast-rich lighting, fitting background, red accents; hardware as illustration).
2. **One motif per news item; translations share the same motif.** Never reuse another article's motif. Never replace shared legacy images globally; existing inline images stay untouched.
3. **Missing image = open item.** If no suitable image exists, keep the draft unpublished / report the missing image and request image generation (e.g. via Codex/OpenCode image generation). Do not publish without its own motif.
4. **Formats:** WebP for the website + JPEG (1200 x 630, sRGB) for social media; WebP target < 250 kB; originals archived internally; test at 300 x 158 and on mobile.
5. **Per-language alt text** for every translation; set `og:image` / `twitter:image` to the absolute HTTPS URL of the JPEG with matching alt text, dimensions 1200 x 630 and `twitter:card=summary_large_image`; update JSON-LD article image; no duplicate meta tags.
6. **Only approved final images** of the current package are used; archive variants and separate drafts (e.g. New Year greetings) must never be published or scheduled without explicit instruction.
7. **Verify before/after:** HTTP status, visible motif, alt text, social image, dimensions, loading behaviour; keep backups of previous featured image IDs and social metadata for rollback; document deviations.
8. **No "100M"/parameter-count claims or unreleased base-model names** in public announcements unless explicitly approved.

Status/evidence: image package for 31.12.2026 installed; installation report kept in the internal website operations records (not part of this public repository).

## Maskottchen & Startseitenmotive (verbindlich ab 31.12.2026)
- **Jedes Newsbild** zeigt den **rot-weissen metallischen Roboterpinguin** als gut erkennbaren Teil der Szene, zusaetzlich zum kleinen unveraenderten CorBian-Logo. Die Figur ist das offizielle CorBian-Maskottchen (rubinrote Panzerung, helle Titanplatten, schwarze Augenmaske, leuchtend blaue mechanische Iris, kurzer goldener Schnabel). Referenzbild bei der Bildgenerierung mitgeben (Startseite, Polarlicht: `corbian-metallpinguin-polarlicht.webp`). Praezisierung 31.12.2026; bis zur Lieferung des Codex-Aktualisierungspakets (vier bisherige News ohne Maskottchen, drei wiederverwendete Grafiken im Fliesstext) keine parallele Bildgenerierung.
- Das korrigierte Polarlicht-Motiv `corbian-metallpinguin-polarlicht.webp` ersetzt gestalterisch den verworfenen gefiederten Pinguin (Altvariante nur intern, nie in Entwuerfen/Website).
- Die 5 aktuellen News-Motive und das KI-Titelbild mit Doppelhelix bleiben unveraendert. Neujahr 2027 (Happy New Year) ist nur ein Entwurf, nicht posten/terminieren.
- Startseitenmotive (Paket 2026-12-31, Vorschau geprueft 360/768/1024/1440 in 6 Sprachen): 01 Hero rechts in `.hero__grid` (Vergleichstabelle vollstaendig nach `#why`), 02 Systemschichten neben `#overview`, 03 Labor nach `#validation .validation-stats` (als Illustration kennzeichnen); 04/05 Reserve fuer `#install`/`#proven`. Nur Hero mit hoher Prioritaet laden, tiefere Motive lazy/async; keine technischen Nachweise durch Zeichnungen ersetzen. Einbau nur nach Freigabe.
