# Boot-Memory-Policy (CMA) - Source of Truth

Stand 31.12.2026. Dieses Dokument ist die dauerhafte Verankerung der Boot- und
Speicherparameter fuer CorBian (keine Einmal-Aenderung nur auf dem Board).

## CMA-Groesse: `cma=192M` (verbindlich)

Source of Truth sind ausschliesslich die CorBian-Quellen:

| Ort | Inhalt |
|---|---|
| `boot/corbian.env.template` | `extraargs=cma=192M` |
| `boot/boot.cmd` | `setenv extraargs "cma=192M"` (Default, falls keine `corbian.env`) |
| `scripts/rootfs-customize.sh` | Build-Abbruch, wenn `extraargs=cma=192M` in `corbian.env` fehlt |
| `scripts/build-media.sh` | Build-Abbruch, wenn `extraargs=cma=192M` in `corbian.env` fehlt |
| `tests/test-boot-cma.sh` | Mandatory-Test (in `tests/run-all.sh`) fuer Template, Default, Skripte, Doku |

Board-Beleg (31.12.2026, read-only): `/proc/cmdline` enthaelt `cma=192M`,
`CmaTotal: 196608 kB` (192 MiB). DTB `linux,cma-default` wird durch `cma=`
ueberschrieben (dmesg: "Skipping dt linux,cma-default node in favor for cma=
kernel param"). `no_console_suspend consoleblank=0 loglevel=1 fsck.fix=yes
fsck.repair=yes net.ifnames=0` stammen aus dem Build und sind unveraendert.

## Regeln fuer Aenderungen

1. Jede Aenderung an CMA/Bootargs wird in CorBian (Template **und** `boot.cmd`,
   Skript-Checks, Test, Doku, Commit) gemacht - nie nur auf dem Board.
2. Kein unkoordinierter Reboot: Board-Reboot nur mit Mailbox-Lock
   (`opencode-mailbox lock acquire corllama-board ... --project CorLlama`),
   UART-Request (`.json` via Relay, `.ready` abwarten) und Boot-ID-Nachweis
   (`06da7b46-8393-4e44-a517-9456b0305e1f` bis Aenderung).
3. Vor/nach jeder Speicher-Aenderung messen: `/proc/cmdline`, `CmaTotal`,
   `CmaFree`, `free -m`, Backend-RSS, Request-Latenz/TTFT; Werte im Report/STATUS.
4. Hoehere CMA ist kein Selbstzweck (weniger System-RAM, Fragmentierung bleibt:
   6144-Seiten-Head-Allokation scheiterte trotz 24k freier Seiten). Zuerst die
   plausiblen Hebel nutzen (siehe unten), erst danach Bootargs/Kernel.

## Bekannte Speicherhebel (Stand 31.12.2026)

- **`CORLLAMA_TPU_HEAD_XV=1`** (Haupthebel bei dauerhaft geladenem Backend):
  LM-Head (32768x768 INT8 = 25.165.824 B = 6144 Seiten) entfaellt im CMA, kein
  Nachladen noetig; Board-A/B mit UART-Relay (Windows-Koordinator) und
  Lock/Boot-ID vorbereiten, Messwerte CmaFree/RSS/TTFT dokumentieren.
- **Backend bleibt dauerhaft geladen (KEINE Idle-Stop-/On-Demand-Policy)**:
  CorAgent muss ohne Nachladen antworten (Nutzer-Vorgabe 31.12.2026). Das
  Backend (`18217`) belegt ~184 MiB CMA und bleibt aktiv; Ladezeit ist kein
  akzeptabler Kompromiss.
- **Board-Test-Gates**: Backend nur falls unvermeidbar kurz koordiniert stoppen
  (Lock + UART-Request) und sofort wieder starten; Ladezeit dokumentieren.
  Sonst Speicherreserve konfigurieren (Head-XV, Puffer-Reduktion), nicht Dienst
  stoppen.
- **Weitere Puffer-Reduktionen**: nur solche, die Ladezeit und Qualitaet nicht
  verschlechtern (z. B. KV-/Scratch-Puffer, Head-XV), jeweils mit Messung
  (CmaFree, RSS, TTFT) und Test.
- **Konfig-Optionen**: nur mit Doku/Test/Commit in CorBian/CorBian, keine
  Ad-hoc-Envs.

## Kernel-Regel

Kernel-Aenderungen (z. B. CMA-Reserve/Allocator-Verhalten) nur wenn die obigen
Hebel nachweislich nicht reichen; mit Begruendung, CorBian-Patch/Config,
Reproduzier-/Build-Test (`scripts/check-kernel-reproducible.sh`) und Commit.
Bestehende Kernel-Kanaele: `kernel/config-7.3.10-corevo`,
`kernel/config-7.3.10-corevo-xtheadvector-exp`, `kernel/patches/`.
