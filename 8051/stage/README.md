# Stage package manifest

`MANIFEST.sha256` records the verified hashes of the Round-2 board test
package (`corbian-8051-stage-20270102-r2.tgz`, 706,564 B, sha256
`d09de7dc3f494a991136b519eb051c404a700bcf4938756278ed4baa1ee950f2`):

- `aarch64/bin/corbian-8051`, `aarch64/bin/corbian-8051.ko`
- `riscv64/bin/corbian-8051`, `riscv64/bin/corbian-8051.ko`
- `firmware/heartbeat-v2.a51`, `.bin`, `.hex`, `.manifest.json`
- `8051-TESTPLAN-COM13.md` (copy of `../docs/8051-TESTPLAN-COM13.md` in the
  stage package)

Prebuilt tool/module binaries, firmware copies and staging tarballs are build
artifacts and are not tracked in git. Firmware sources and generated images
are in `../firmware/`, sources and build instructions in `../README.md`, and
the verified hashes and board results in `../docs/BOARD-TEST-20270102.md`.
The Debian package `corbian-8051` 0.2.1 is built from the repository tree via
`../packaging/corbian-8051/build-deb.sh` and is live in APT `main` for
riscv64 and arm64.
