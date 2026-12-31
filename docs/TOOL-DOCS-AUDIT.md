# Tool-/Service-Dokumentations-Audit (Stand 31.12.2026)

Ziel: jedes ausgelieferte bzw. installierte Kommandozeilen-Tool hat `--help`
bzw. usage, eine Manpage (Abschnitt 1/7/8) und eine Paket-README in
`/usr/share/doc/<paket>/README.md`. Eigenentwicklungen: CPUL-1.0
(`LicenseRef-CPUL-1.0` + Copyright-Zeile). Drittteile nicht umlizenziert.

## CorBian-Pakete (umgesetzt, gebaut im lokalen apt-Repo)

| Paket | Tool (Pfad) | --help/usage | Manpage | README | Status |
|---|---|---|---|---|---|
| corbian-repo 0.1.8 | corbian-update (`/usr/bin`) | ja (`-h/--help`) | `corbian-update.1` neu | ja (neu im Paket) | erledigt |
| corbian-repo 0.1.8 | corbian-doctor (`/usr/bin`) | ja (`-h/--help`) | `corbian-doctor.1` neu | ja | erledigt |
| corbian-repo 0.1.8 | corbian-snapshot-pin (`/usr/sbin`) | ja (`-h/--help`) | `corbian-snapshot-pin.1` neu | ja | erledigt |
| corbian-repo 0.1.8 | corbian-boot-config (`/usr/sbin`) | ja (`help`/`-h`) | `corbian-boot-config.8` neu | ja | erledigt |
| corbian-hw-detect 0.1.1 | corbian-hw-detect (`/usr/bin`) | ja | `corbian-hw-detect.1` neu | ja | erledigt |
| corbian-hw-detect 0.1.1 | corbian-kernel-select (`/usr/bin`) | ja | `corbian-kernel-select.1` neu | ja | erledigt |
| corbian-firmware-fip 0.1.2 | fip-install (`/usr/lib/corbian`) | internes Skript | `fip-install.8` neu | ja neu | erledigt (Packet) |
| corbian-c906l 0.1.1 | c906l-ctrl (`/usr/sbin`) | **neu** `-h/--help` Exit 0 ohne /dev/mem | `c906l-ctrl.8` neu | ja neu | erledigt |
| corbian-c906l 0.1.1 | Broker/Units | Fehler listet Befehle | `corbian-c906l.7` neu | ja | erledigt |
| corbian-keyring 0.1.2 | keyring-Datei (kein CLI) | n/a | n/a | ja (neu im Paket) | erledigt |
| corbian-platform 0.1.12 | first-boot/usb-gadget Dienste | n/a (intern) | n/a | ja neu | erledigt |
| corbian-linux-image | corbian-boot-confirm, corbian-stock-rollback (`/usr/sbin`) | intern | `corbian-boot-confirm.8`, `corbian-stock-rollback.8` in Kernel-Build-Hook | ja neu | Manpages im Build-Skript verdrahtet (naechster Kernel-Paketbau) |
| corbian-linux-dtb | DTB-Datei (kein CLI) | n/a | n/a | ja neu | erledigt |
| corbian-firmware-aic8800 | Firmware-Dateien (kein CLI) | n/a | n/a | README (neu im Paket) | erledigt (Firmware-Drittteil, Packaging CPUL-1.0) |

Mechanik: `packaging/build-packages.sh` gzippt `packaging/<pkg>/man/*.[178]`
deterministisch (`gzip -9 -n`) nach `/usr/share/man/manN/` und installiert
`packaging/<pkg>/README.md` nach `/usr/share/doc/<pkg>/README.md`.
Test `tests/test-docs-man.sh` (Mandatory in `tests/run-all.sh`) prueft
README/Manpages/SPDX und `--help` der host-sicheren Tools.

## CorBian-Repo (Board-/Admin-Tools, nicht als eigenes CorBian-Paket)

Inventar (aus `find tools`), Status:

| Tool | Pfad im Repo | --help/usage | Doku | Status |
|---|---|---|---|---|
| c906l-ctrl (Quelle) | `tools/c906l/c906l-ctrl.c` | neu `-h/--help` | Manpage im CorBian-Paket; Spec `docs/C906L-SHM-ABI.md` | erledigt |
| c906l_broker.py | `tools/p09-opt-v5/admin/payload/...` | Fehler mit Befehlsliste | Paket-README + Manpage | erledigt |
| corbian-admin-{check,apply,setup,revert}.sh | `tools/p09-opt-v5/admin/` | usage vorhanden (Skripte) | `tools/p09-opt-v5/admin/README.md` (Restore-Checkliste) | Doku vorhanden, keine Manpage (Admin-Repo-Tools) -> offen optional |
| corbian-fip-guard.sh / corbian-fip-write.sh | `tools/c906l/` | usage im Skript | `tools/c906l/README.md` | Doku vorhanden, Manpage offen |
| corbian-lifecycle-ctl | `tools/board-maintenance/` | usage teils | Board-Maintenance-Doku | offen: Manpage/README pruefen |
| corbian-readiness, corbian-forecast, corbian-pico-check | `tools/restore-1217/` | Skripte | `docs/` (uebergreifend) | offen: Einzel-Manpages nicht vorhanden |
| corbian-knowledge-mcp / knowledge-sync | `tools/` | MCP-Server | Knowledge-Doku | offen: Manpage (7/8) optional |
| corbian-storage-check.sh | `tools/db/` | usage im Skript | Doku | offen: Manpage optional |
| corbian-{boot,hardware}-* Helfer | `tools/boot/board/` | interne Boot-Helfer | Boot-Doku | n/a (intern), optional Abschnitt 8 |

Diese CorBian-Tools werden ueber das CorBian-Admin-/Deploy-Bundle auf das Board
gebracht, nicht ueber apt; Manpages/README liessen sich dort mitliefern.
Naechster Schritt (offen): corbian-Wrapper-Manpages in `docs/man/` + Deployment
ins Board-Rootfs, sofern keine Betriebsunterbrechung noetig ist.

## CorLlama-Privat (Projekt-/Benchmark-Skripte)

| Tool | Pfad | Doku | Status |
|---|---|---|---|
| r4_candidate_eval.py | `scripts/` | Docstring/`--help`, STATUS/Benchmarks | vorhanden (Projekt-Skript, kein Systembefehl) |
| selquant_compare.py, selquant_compare etc. | `scripts/` | `--help`, Benchmarks-Reporte | vorhanden |
| r5_val_sanity.py, build_r5_contrast_families.py, build_evo11_mix.py | `scripts/`/`coragent/` | Docstrings/Manifeste, `docs/R5-EVO11-TRAINING-PLAN-20261231.md` | vorhanden |
| board_toam_v2.sh, board_tmvs_calibration.sh | `scripts/` | `docs/RUNBOOK-2026-12-30.md` | vorhanden |
| corbian_board_runner.py, hf_to_gguf_toam.py | `scripts/` | Docstrings, `docs/ACER-ACCESS.md` | vorhanden |

CorLlama-Skripte sind private Projekt-Tools (kein Systempaket, kein Manpage-
Pflichtumfeld); Nutzung ist ueber `--help`/Docstrings und Docs abgedeckt.
