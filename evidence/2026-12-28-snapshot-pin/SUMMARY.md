# Debian snapshot pin validation (2026-12-28)

## Scope
- `corbian-snapshot-pin` helper (in `corbian-repo` 0.1.3 source) pins the
  Debian APT sources of the Milk-V Duo S to a fixed snapshot.debian.org
  timestamp: `20261130T210532Z`.
- Suites: `trixie`, `trixie-updates`, `trixie-backports` from
  `https://snapshot.debian.org/archive/debian/20261130T210532Z` and
  `trixie-security` from
  `https://snapshot.debian.org/archive/debian-security/20261130T210532Z`.
- `Check-Valid-Until: no` is set because snapshot Release metadata is
  historical and its Valid-Until may be in the past.
- Before changing `/etc/apt/sources.list.d/debian.sources`, the helper saves a
  copy to `/var/backups/corbian/snapshot-pin/debian.sources`; `disable`
  restores it.

## Board validation
- `corbian-snapshot-pin check`: all four Release URLs returned HTTP 200.
- `corbian-snapshot-pin enable`: backup created, pinned sources written
  (`after.txt`, `before.sha256`, `enable.log`, `status.log`).
- `apt-get update` against the pinned snapshot succeeded (RC 0, 13.9 MB
  fetched; `apt-update.log`, `apt-update.rc`).
- `apt-get -s upgrade` succeeded (RC 0; one candidate `linux-libc-dev` from
  snapshot; no install performed; `apt-sim-upgrade.log`).
- `apt-cache policy` showed `bash`, `ca-certificates` and `openssh-server`
  candidates from the fixed snapshot archives (`policy.txt`).
- Board was left pinned to the snapshot after validation; the original
  `debian.sources` backup remains available for `corbian-snapshot-pin disable`.

## Limits
- Snapshot is fixed at 2026-11-30; security updates newer than that snapshot
  are not included. The helper is opt-in and can be disabled to return to the
  standard Debian archives.
- The package change is in the repository source; publication to the public
  APT repository is a separate deployment step.
