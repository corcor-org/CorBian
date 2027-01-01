# CorBian Installer for Windows, Linux and macOS

![CorBian Installer for Windows, Linux and macOS. The red metal penguin holds a microSD card above a Milk-V Duo S.](../assets/branding/corbian-installer-windows-linux-macos.webp)

Write the CorBian 0.3.1 SD-card image (`CorBian-DuoS-riscv64-sd.img.xz`) to a microSD card from **Windows, Linux or macOS**, then boot the Milk-V Duo S (Sophgo SG2000, RISC-V 64-bit). The illustration shows a **microSD card** installation. The eMMC USB package (`CorBian-DuoS-riscv64-emmc-usb.zip`) is installed separately with the official Milk-V CviBurn USB BootROM procedure described in [INSTALL-EMMC.md](INSTALL-EMMC.md); it is not covered by the microSD steps below and is not promised from every host.

The 0.3.1 images boot the experimental XTheadVector kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`. Project overview: [README.md](../README.md) | Documentation index: [README.md](README.md) | Website: https://corbian.corcor.org/ | AI summary: https://corbian.corcor.org/llms.txt | Release notes: [RELEASE-NOTES-0.3.1.md](RELEASE-NOTES-0.3.1.md).

- Detailed SD guide: [INSTALL-SD.md](INSTALL-SD.md)
- Copy-paste prompts (English): [AI-INSTALL-PROMPTS.md](AI-INSTALL-PROMPTS.md)
- Release and checksums: https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 — SD image SHA-256 `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f`; eMMC package SHA-256 `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a`

Languages: [English](#english) · [Deutsch](#deutsch) · [中文](#中文) · [Français](#français) · [Español](#español) · [Русский](#русский)

## English

### Windows

1. Download `CorBian-DuoS-riscv64-sd.img.xz` and `SHA256SUMS` from the [v0.3.1 release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1).
2. Verify the checksum in PowerShell or cmd: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256` — compare with the SD line in `SHA256SUMS`.
3. Write the image to the whole microSD card with balenaEtcher or Raspberry Pi Imager ("Use custom image"). If the tool does not accept `.xz`, extract the `.img` with 7-Zip first. Writing erases all data on the card.
4. Insert the card into the Milk-V Duo S, connect USB-C power and boot.
5. Connect via USB-C NCM (`ssh root@192.168.42.1`) or serial console (`ttyS0`, 115200 8N1). Initial login: `root` / `corcor`; the password is expired and must be changed on first login.

### Linux

1. Download `CorBian-DuoS-riscv64-sd.img.xz` and `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing`
3. Find the whole-card device with `lsblk`, then write: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync` (replace `/dev/sdX` with the whole card, e.g. `/dev/sdb`, never `/dev/sdb1`).
4. Insert the card, connect power and boot. Log in via USB-C NCM (`ssh root@192.168.42.1`) or serial console; initial login `root` / `corcor`, new password required.

### macOS

1. Download `CorBian-DuoS-riscv64-sd.img.xz` and `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing` (or `shasum -a 256 -c SHA256SUMS --ignore-missing`).
3. Find the whole-card disk with `diskutil list`, then write: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m` (replace `N` with the whole card, e.g. `/dev/rdisk2`, never a partition).
4. Insert the card, connect power and boot; initial login `root` / `corcor`, new password required.

**Copy-paste prompt (AI assistant)**

````text
Install CorBian 0.3.1 on a Milk-V Duo S (Sophgo SG2000, 512 MB) from the official SD-card image. Host: <Windows|Linux|macOS>.
Release files: CorBian-DuoS-riscv64-sd.img.xz and SHA256SUMS from https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 (SD SHA-256 33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f).

Rules:
- Never guess a block device. Ask me to confirm the whole microSD card device before writing; writing erases the card.
- Verify the SHA-256 of the .xz against SHA256SUMS before writing and stop on a mismatch.
- Write the raw decompressed image to the whole card (not to a partition and not by copying the file onto a formatted card).
- Do not flash or modify the eMMC, boot0/boot1 or the board bootloader. The eMMC USB package uses the separate CviBurn procedure (docs/INSTALL-EMMC.md).
- First login is root / corcor; the password is expired and must be changed immediately on the first console or SSH login. Do not write passwords or Wi-Fi credentials into scripts or logs.
- After login, switch SSH to key-only authentication: add my OpenSSH public key to /root/.ssh/authorized_keys, create /etc/ssh/sshd_config.d/20-local.conf with PermitRootLogin prohibit-password, PasswordAuthentication no, KbdInteractiveAuthentication no, run `sshd -t && systemctl reload ssh` and verify key login in a second session first. Keep the root password for serial/local console recovery.

Steps:
1. Windows: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256`, then write with balenaEtcher or Raspberry Pi Imager (extract .img with 7-Zip if .xz is not accepted). Linux: `sha256sum -c SHA256SUMS --ignore-missing`, find the whole card with `lsblk`, write with `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=<WHOLE_CARD_DEVICE> bs=4M conv=fsync status=progress && sync`. macOS: `shasum -a 256 -c SHA256SUMS --ignore-missing`, find the whole card with `diskutil list`, write with `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m`.
2. Insert the microSD card into the Milk-V Duo S and connect USB-C power. Keep the card inserted; first boot takes about one minute.
3. Connect via USB-C NCM gadget `ssh root@192.168.42.1` (DHCP pool 192.168.42.136-139) or the serial console ttyS0 115200 8N1 (J3: pin 6 GND, pin 8 UART0_TX, pin 10 UART0_RX, 3.3 V; never J4).
4. Log in as root / corcor and set a new root password when prompted. Apply the SSH hardening above. Verify with `uname -r` (expect 7.3.10-corevo-xtheadvector-exp), `findmnt -no SOURCE,FSTYPE,UUID / /boot` (root UUID c0b1a001-0000-4000-8000-000000000001, /boot UUID 4342-3031), `systemctl --failed`, `corbian-doctor` (expect 17/17 PASS) and `c906l-ctrl status` (expect ok, running 1).

Ask me before every destructive command and guide me through the physical steps. Report what succeeded and any failure honestly.
````

## Deutsch

### Windows

1. `CorBian-DuoS-riscv64-sd.img.xz` und `SHA256SUMS` aus dem [v0.3.1-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) herunterladen.
2. Prüfsumme in PowerShell oder cmd prüfen: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256` — mit der SD-Zeile in `SHA256SUMS` vergleichen.
3. Das Image mit balenaEtcher oder Raspberry Pi Imager („Use custom image“) auf die ganze microSD-Karte schreiben. Akzeptiert das Werkzeug kein `.xz`, zuerst mit 7-Zip die `.img` entpacken. Das Schreiben löscht alle Daten auf der Karte.
4. Karte in das Milk-V Duo S einsetzen, USB-C-Strom anschließen und booten.
5. Verbindung über USB-C-NCM (`ssh root@192.168.42.1`) oder serielle Konsole (`ttyS0`, 115200 8N1). Erste Anmeldung: `root` / `corcor`; das Passwort ist abgelaufen und muss bei der ersten Anmeldung geändert werden.

### Linux

1. `CorBian-DuoS-riscv64-sd.img.xz` und `SHA256SUMS` herunterladen.
2. `sha256sum -c SHA256SUMS --ignore-missing`
3. Das ganze Karten-Gerät mit `lsblk` ermitteln, dann schreiben: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync` (`/dev/sdX` durch die ganze Karte ersetzen, z. B. `/dev/sdb`, niemals `/dev/sdb1`).
4. Karte einsetzen, Strom anschließen und booten. Anmeldung über USB-C-NCM (`ssh root@192.168.42.1`) oder serielle Konsole; erste Anmeldung `root` / `corcor`, neues Passwort erforderlich.

### macOS

1. `CorBian-DuoS-riscv64-sd.img.xz` und `SHA256SUMS` herunterladen.
2. `sha256sum -c SHA256SUMS --ignore-missing` (oder `shasum -a 256 -c SHA256SUMS --ignore-missing`).
3. Die ganze Karten-Disk mit `diskutil list` ermitteln, dann schreiben: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m` (`N` durch die ganze Karte ersetzen, z. B. `/dev/rdisk2`, niemals eine Partition).
4. Karte einsetzen, Strom anschließen und booten; erste Anmeldung `root` / `corcor`, neues Passwort erforderlich.

**Copy-und-Paste-Prompt (KI-Assistent)**

````text
Installiere CorBian 0.3.1 auf einem Milk-V Duo S (Sophgo SG2000, 512 MB) aus dem offiziellen SD-Karten-Image. Host: <Windows|Linux|macOS>.
Release-Dateien: CorBian-DuoS-riscv64-sd.img.xz und SHA256SUMS aus https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 (SD-SHA-256 33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f).

Regeln:
- Kein Blockgerät raten. Lass mich das ganze microSD-Karten-Gerät bestätigen, bevor geschrieben wird; das Schreiben löscht die Karte.
- Prüfe die SHA-256 der .xz vor dem Schreiben gegen SHA256SUMS und stoppe bei Abweichung.
- Schreibe das entpackte Roh-Image auf die ganze Karte (nicht auf eine Partition und nicht durch Kopieren der Datei auf eine formatierte Karte).
- eMMC, boot0/boot1 und den Board-Bootloader nicht flashen oder verändern. Das eMMC-USB-Paket nutzt das separate CviBurn-Verfahren (docs/INSTALL-EMMC.md).
- Erste Anmeldung ist root / corcor; das Passwort ist abgelaufen und muss bei der ersten Konsolen- oder SSH-Anmeldung sofort geändert werden. Keine Passwörter oder WLAN-Zugangsdaten in Skripte oder Logs schreiben.
- Nach der Anmeldung SSH auf reine Schlüssel-Authentifizierung umstellen: meinen OpenSSH-Public-Key in /root/.ssh/authorized_keys eintragen, /etc/ssh/sshd_config.d/20-local.conf mit PermitRootLogin prohibit-password, PasswordAuthentication no, KbdInteractiveAuthentication no anlegen, `sshd -t && systemctl reload ssh` ausführen und den Schlüssel-Login zuerst in einer zweiten Sitzung prüfen. Das Root-Passwort für die serielle/lokale Konsole als Wiederherstellung behalten.

Schritte:
1. Windows: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256`, dann mit balenaEtcher oder Raspberry Pi Imager schreiben (ggf. .img mit 7-Zip entpacken). Linux: `sha256sum -c SHA256SUMS --ignore-missing`, ganze Karte mit `lsblk` finden, schreiben mit `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=<WHOLE_CARD_DEVICE> bs=4M conv=fsync status=progress && sync`. macOS: `shasum -a 256 -c SHA256SUMS --ignore-missing`, ganze Karte mit `diskutil list` finden, schreiben mit `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m`.
2. microSD-Karte in das Milk-V Duo S einsetzen und USB-C-Strom anschließen. Karte stecken lassen; der erste Start dauert etwa eine Minute.
3. Verbindung über USB-C-NCM-Gadget `ssh root@192.168.42.1` (DHCP-Pool 192.168.42.136-139) oder serielle Konsole ttyS0 115200 8N1 (J3: Pin 6 GND, Pin 8 UART0_TX, Pin 10 UART0_RX, 3,3 V; niemals J4).
4. Als root / corcor anmelden und bei Aufforderung ein neues Root-Passwort setzen. Die SSH-Härtung oben anwenden. Prüfen mit `uname -r` (erwartet 7.3.10-corevo-xtheadvector-exp), `findmnt -no SOURCE,FSTYPE,UUID / /boot` (Root-UUID c0b1a001-0000-4000-8000-000000000001, /boot-UUID 4342-3031), `systemctl --failed`, `corbian-doctor` (erwartet 17/17 PASS) und `c906l-ctrl status` (erwartet ok, running 1).

Frage vor jedem destruktiven Befehl nach und führe mich durch die physischen Schritte. Berichte ehrlich, was geklappt hat und was fehlgeschlagen ist.
````

## 中文

### Windows

1. 从 [v0.3.1 发布页](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) 下载 `CorBian-DuoS-riscv64-sd.img.xz` 和 `SHA256SUMS`。
2. 在 PowerShell 或 cmd 中校验：`certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256`，与 `SHA256SUMS` 中的 SD 行比较。
3. 使用 balenaEtcher 或 Raspberry Pi Imager（“Use custom image”）将镜像写入整张 microSD 卡。若工具不接受 `.xz`，先用 7-Zip 解压出 `.img`。写入会擦除卡上全部数据。
4. 将卡插入 Milk-V Duo S，连接 USB-C 电源并启动。
5. 通过 USB-C NCM（`ssh root@192.168.42.1`）或串口控制台（`ttyS0`，115200 8N1）连接。初始登录：`root` / `corcor`；密码已过期，首次登录时必须修改。

### Linux

1. 下载 `CorBian-DuoS-riscv64-sd.img.xz` 和 `SHA256SUMS`。
2. `sha256sum -c SHA256SUMS --ignore-missing`
3. 用 `lsblk` 确认整张卡设备，然后写入：`xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync`（将 `/dev/sdX` 替换为整张卡，例如 `/dev/sdb`，绝不能是 `/dev/sdb1`）。
4. 插入卡、接通电源并启动。通过 USB-C NCM（`ssh root@192.168.42.1`）或串口控制台登录；初始登录 `root` / `corcor`，需设置新密码。

### macOS

1. 下载 `CorBian-DuoS-riscv64-sd.img.xz` 和 `SHA256SUMS`。
2. `sha256sum -c SHA256SUMS --ignore-missing`（或 `shasum -a 256 -c SHA256SUMS --ignore-missing`）。
3. 用 `diskutil list` 确认整张卡的磁盘，然后写入：`xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m`（将 `N` 替换为整张卡，例如 `/dev/rdisk2`，绝不能是分区）。
4. 插入卡、接通电源并启动；初始登录 `root` / `corcor`，需设置新密码。

**复制粘贴提示词（AI 助手）**

````text
请从官方 SD 卡镜像在 Milk-V Duo S（Sophgo SG2000，512 MB）上安装 CorBian 0.3.1。主机：<Windows|Linux|macOS>。
发布文件：从 https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 获取 CorBian-DuoS-riscv64-sd.img.xz 与 SHA256SUMS（SD SHA-256 33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f）。

规则：
- 不要猜测块设备。写入前请让我确认整张 microSD 卡设备；写入会擦除卡上全部数据。
- 写入前用 SHA256SUMS 校验 .xz 的 SHA-256，不一致立即停止。
- 将解压后的原始镜像写入整张卡（不要写入分区，也不要直接复制文件到已格式化的卡）。
- 不要刷写或修改 eMMC、boot0/boot1 或板载引导程序。eMMC USB 包使用单独的 CviBurn 流程（docs/INSTALL-EMMC.md）。
- 首次登录为 root / corcor；密码已过期，首次串口或 SSH 登录时必须立即修改。不要把密码或 Wi-Fi 凭据写入脚本或日志。
- 登录后将 SSH 改为仅密钥认证：将我的 OpenSSH 公钥加入 /root/.ssh/authorized_keys，创建 /etc/ssh/sshd_config.d/20-local.conf，内容为 PermitRootLogin prohibit-password、PasswordAuthentication no、KbdInteractiveAuthentication no，执行 `sshd -t && systemctl reload ssh`，并先在第二个会话中验证密钥登录。保留 root 密码用于串口/本地控制台恢复。

步骤：
1. Windows：`certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256`，然后用 balenaEtcher 或 Raspberry Pi Imager 写入（如不支持 .xz，用 7-Zip 解压 .img）。Linux：`sha256sum -c SHA256SUMS --ignore-missing`，用 `lsblk` 找到整张卡，执行 `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=<WHOLE_CARD_DEVICE> bs=4M conv=fsync status=progress && sync`。macOS：`shasum -a 256 -c SHA256SUMS --ignore-missing`，用 `diskutil list` 找到整张卡，执行 `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m`。
2. 将 microSD 卡插入 Milk-V Duo S 并接通 USB-C 电源。保持卡插入；首次启动约需一分钟。
3. 通过 USB-C NCM `ssh root@192.168.42.1`（DHCP 池 192.168.42.136-139）或串口控制台 ttyS0 115200 8N1（J3：引脚 6 GND、引脚 8 UART0_TX、引脚 10 UART0_RX，3.3 V；切勿使用 J4）连接。
4. 以 root / corcor 登录并按提示设置新的 root 密码。应用上述 SSH 加固。用 `uname -r`（应为 7.3.10-corevo-xtheadvector-exp）、`findmnt -no SOURCE,FSTYPE,UUID / /boot`（root UUID c0b1a001-0000-4000-8000-000000000001，/boot UUID 4342-3031）、`systemctl --failed`、`corbian-doctor`（应为 17/17 PASS）和 `c906l-ctrl status`（应为 ok, running 1）验证。

每个破坏性命令前先询问我，并引导我完成物理操作。如实报告成功与失败。
````

## Français

### Windows

1. Téléchargez `CorBian-DuoS-riscv64-sd.img.xz` et `SHA256SUMS` depuis la [release v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1).
2. Vérifiez la somme de contrôle dans PowerShell ou cmd : `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256` — comparez avec la ligne SD de `SHA256SUMS`.
3. Écrivez l'image sur la carte microSD entière avec balenaEtcher ou Raspberry Pi Imager (« Use custom image »). Si l'outil n'accepte pas `.xz`, extrayez d'abord le `.img` avec 7-Zip. L'écriture efface toutes les données de la carte.
4. Insérez la carte dans le Milk-V Duo S, branchez l'alimentation USB-C et démarrez.
5. Connectez-vous via USB-C NCM (`ssh root@192.168.42.1`) ou la console série (`ttyS0`, 115200 8N1). Première connexion : `root` / `corcor` ; le mot de passe est expiré et doit être changé à la première connexion.

### Linux

1. Téléchargez `CorBian-DuoS-riscv64-sd.img.xz` et `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing`
3. Identifiez le périphérique de la carte entière avec `lsblk`, puis écrivez : `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync` (remplacez `/dev/sdX` par la carte entière, p. ex. `/dev/sdb`, jamais `/dev/sdb1`).
4. Insérez la carte, branchez l'alimentation et démarrez. Connexion via USB-C NCM (`ssh root@192.168.42.1`) ou console série ; première connexion `root` / `corcor`, nouveau mot de passe requis.

### macOS

1. Téléchargez `CorBian-DuoS-riscv64-sd.img.xz` et `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing` (ou `shasum -a 256 -c SHA256SUMS --ignore-missing`).
3. Identifiez le disque de la carte entière avec `diskutil list`, puis écrivez : `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m` (remplacez `N` par la carte entière, p. ex. `/dev/rdisk2`, jamais une partition).
4. Insérez la carte, branchez l'alimentation et démarrez ; première connexion `root` / `corcor`, nouveau mot de passe requis.

**Prompt à copier-coller (assistant IA)**

````text
Installe CorBian 0.3.1 sur un Milk-V Duo S (Sophgo SG2000, 512 Mo) à partir de l'image SD officielle. Hôte : <Windows|Linux|macOS>.
Fichiers de release : CorBian-DuoS-riscv64-sd.img.xz et SHA256SUMS depuis https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 (SHA-256 SD 33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f).

Règles :
- Ne jamais deviner un périphérique de bloc. Demande-moi de confirmer le périphérique de la carte microSD entière avant l'écriture ; l'écriture efface la carte.
- Vérifie le SHA-256 du .xz par rapport à SHA256SUMS avant l'écriture et arrête-toi en cas de différence.
- Écris l'image brute décompressée sur la carte entière (pas sur une partition et pas en copiant le fichier sur une carte formatée).
- Ne flashe ni ne modifie l'eMMC, boot0/boot1 ou le bootloader de la carte. Le paquet USB eMMC utilise la procédure CviBurn séparée (docs/INSTALL-EMMC.md).
- La première connexion est root / corcor ; le mot de passe est expiré et doit être changé immédiatement à la première connexion console ou SSH. N'écris jamais de mots de passe ni d'identifiants Wi-Fi dans des scripts ou des journaux.
- Après connexion, passe SSH en authentification par clé uniquement : ajoute ma clé publique OpenSSH dans /root/.ssh/authorized_keys, crée /etc/ssh/sshd_config.d/20-local.conf avec PermitRootLogin prohibit-password, PasswordAuthentication no, KbdInteractiveAuthentication no, exécute `sshd -t && systemctl reload ssh` et vérifie d'abord la connexion par clé dans une seconde session. Conserve le mot de passe root pour la récupération via la console série/locale.

Étapes :
1. Windows : `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256`, puis écris avec balenaEtcher ou Raspberry Pi Imager (extraire .img avec 7-Zip si .xz n'est pas accepté). Linux : `sha256sum -c SHA256SUMS --ignore-missing`, trouve la carte entière avec `lsblk`, écris avec `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=<WHOLE_CARD_DEVICE> bs=4M conv=fsync status=progress && sync`. macOS : `shasum -a 256 -c SHA256SUMS --ignore-missing`, trouve la carte entière avec `diskutil list`, écris avec `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m`.
2. Insère la carte microSD dans le Milk-V Duo S et branche l'alimentation USB-C. Garde la carte insérée ; le premier démarrage prend environ une minute.
3. Connecte-toi via le gadget USB-C NCM `ssh root@192.168.42.1` (plage DHCP 192.168.42.136-139) ou la console série ttyS0 115200 8N1 (J3 : broche 6 GND, broche 8 UART0_TX, broche 10 UART0_RX, 3,3 V ; jamais J4).
4. Connecte-toi en root / corcor et définis un nouveau mot de passe root lorsqu'il est demandé. Applique le durcissement SSH ci-dessus. Vérifie avec `uname -r` (attendu 7.3.10-corevo-xtheadvector-exp), `findmnt -no SOURCE,FSTYPE,UUID / /boot` (UUID root c0b1a001-0000-4000-8000-000000000001, UUID /boot 4342-3031), `systemctl --failed`, `corbian-doctor` (attendu 17/17 PASS) et `c906l-ctrl status` (attendu ok, running 1).

Demande-moi avant chaque commande destructive et guide-moi pour les étapes physiques. Signale honnêtement ce qui a réussi et ce qui a échoué.
````

## Español

### Windows

1. Descarga `CorBian-DuoS-riscv64-sd.img.xz` y `SHA256SUMS` desde la [release v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1).
2. Verifica la suma en PowerShell o cmd: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256` — compárala con la línea SD de `SHA256SUMS`.
3. Escribe la imagen en la tarjeta microSD completa con balenaEtcher o Raspberry Pi Imager ("Use custom image"). Si la herramienta no acepta `.xz`, extrae primero el `.img` con 7-Zip. La escritura borra todos los datos de la tarjeta.
4. Inserta la tarjeta en el Milk-V Duo S, conecta la alimentación USB-C e inicia.
5. Conéctate por USB-C NCM (`ssh root@192.168.42.1`) o consola serie (`ttyS0`, 115200 8N1). Primer inicio de sesión: `root` / `corcor`; la contraseña está caducada y debe cambiarse en el primer inicio de sesión.

### Linux

1. Descarga `CorBian-DuoS-riscv64-sd.img.xz` y `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing`
3. Localiza el dispositivo de la tarjeta completa con `lsblk` y escribe: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync` (sustituye `/dev/sdX` por la tarjeta completa, p. ej. `/dev/sdb`, nunca `/dev/sdb1`).
4. Inserta la tarjeta, conecta la alimentación e inicia. Inicia sesión por USB-C NCM (`ssh root@192.168.42.1`) o consola serie; primer inicio de sesión `root` / `corcor`, se requiere nueva contraseña.

### macOS

1. Descarga `CorBian-DuoS-riscv64-sd.img.xz` y `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing` (o `shasum -a 256 -c SHA256SUMS --ignore-missing`).
3. Localiza el disco de la tarjeta completa con `diskutil list` y escribe: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m` (sustituye `N` por la tarjeta completa, p. ej. `/dev/rdisk2`, nunca una partición).
4. Inserta la tarjeta, conecta la alimentación e inicia; primer inicio de sesión `root` / `corcor`, se requiere nueva contraseña.

**Prompt para copiar y pegar (asistente de IA)**

````text
Instala CorBian 0.3.1 en un Milk-V Duo S (Sophgo SG2000, 512 MB) desde la imagen oficial de tarjeta SD. Host: <Windows|Linux|macOS>.
Archivos de la release: CorBian-DuoS-riscv64-sd.img.xz y SHA256SUMS desde https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 (SHA-256 SD 33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f).

Reglas:
- Nunca adivines un dispositivo de bloque. Pídeme confirmar el dispositivo de la tarjeta microSD completa antes de escribir; la escritura borra la tarjeta.
- Verifica el SHA-256 del .xz contra SHA256SUMS antes de escribir y detente si no coincide.
- Escribe la imagen sin comprimir en la tarjeta completa (no en una partición y no copiando el archivo a una tarjeta formateada).
- No flashes ni modifiques la eMMC, boot0/boot1 ni el bootloader de la placa. El paquete USB eMMC usa el procedimiento separado de CviBurn (docs/INSTALL-EMMC.md).
- El primer inicio de sesión es root / corcor; la contraseña está caducada y debe cambiarse de inmediato en el primer inicio de sesión por consola o SSH. No escribas contraseñas ni credenciales Wi-Fi en scripts o registros.
- Tras iniciar sesión, cambia SSH a autenticación solo con clave: añade mi clave pública OpenSSH a /root/.ssh/authorized_keys, crea /etc/ssh/sshd_config.d/20-local.conf con PermitRootLogin prohibit-password, PasswordAuthentication no, KbdInteractiveAuthentication no, ejecuta `sshd -t && systemctl reload ssh` y verifica primero el acceso por clave en una segunda sesión. Conserva la contraseña root para la recuperación por consola serie/local.

Pasos:
1. Windows: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256` y escribe con balenaEtcher o Raspberry Pi Imager (extrae .img con 7-Zip si no acepta .xz). Linux: `sha256sum -c SHA256SUMS --ignore-missing`, localiza la tarjeta completa con `lsblk` y escribe con `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=<WHOLE_CARD_DEVICE> bs=4M conv=fsync status=progress && sync`. macOS: `shasum -a 256 -c SHA256SUMS --ignore-missing`, localiza la tarjeta completa con `diskutil list` y escribe con `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m`.
2. Inserta la tarjeta microSD en el Milk-V Duo S y conecta la alimentación USB-C. Mantén la tarjeta insertada; el primer arranque tarda aproximadamente un minuto.
3. Conéctate mediante el gadget USB-C NCM `ssh root@192.168.42.1` (rango DHCP 192.168.42.136-139) o la consola serie ttyS0 115200 8N1 (J3: pin 6 GND, pin 8 UART0_TX, pin 10 UART0_RX, 3,3 V; nunca J4).
4. Inicia sesión como root / corcor y define una nueva contraseña root cuando se solicite. Aplica el endurecimiento SSH anterior. Verifica con `uname -r` (esperado 7.3.10-corevo-xtheadvector-exp), `findmnt -no SOURCE,FSTYPE,UUID / /boot` (UUID root c0b1a001-0000-4000-8000-000000000001, UUID /boot 4342-3031), `systemctl --failed`, `corbian-doctor` (esperado 17/17 PASS) y `c906l-ctrl status` (esperado ok, running 1).

Pregúntame antes de cada comando destructivo y guíame en los pasos físicos. Informa con sinceridad de lo que funcionó y de lo que falló.
````

## Русский

### Windows

1. Скачайте `CorBian-DuoS-riscv64-sd.img.xz` и `SHA256SUMS` из [релиза v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1).
2. Проверьте контрольную сумму в PowerShell или cmd: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256` — сравните со строкой SD в `SHA256SUMS`.
3. Запишите образ на всю карту microSD с помощью balenaEtcher или Raspberry Pi Imager («Use custom image»). Если программа не принимает `.xz`, сначала распакуйте `.img` через 7-Zip. Запись стирает все данные на карте.
4. Вставьте карту в Milk-V Duo S, подключите питание USB-C и загрузитесь.
5. Подключитесь через USB-C NCM (`ssh root@192.168.42.1`) или последовательную консоль (`ttyS0`, 115200 8N1). Первый вход: `root` / `corcor`; пароль просрочен и должен быть изменён при первом входе.

### Linux

1. Скачайте `CorBian-DuoS-riscv64-sd.img.xz` и `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing`
3. Определите устройство всей карты через `lsblk`, затем запишите: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync` (замените `/dev/sdX` на всю карту, например `/dev/sdb`, но не `/dev/sdb1`).
4. Вставьте карту, подключите питание и загрузитесь. Вход через USB-C NCM (`ssh root@192.168.42.1`) или последовательную консоль; первый вход `root` / `corcor`, требуется новый пароль.

### macOS

1. Скачайте `CorBian-DuoS-riscv64-sd.img.xz` и `SHA256SUMS`.
2. `sha256sum -c SHA256SUMS --ignore-missing` (или `shasum -a 256 -c SHA256SUMS --ignore-missing`).
3. Определите диск всей карты через `diskutil list`, затем запишите: `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m` (замените `N` на всю карту, например `/dev/rdisk2`, но не раздел).
4. Вставьте карту, подключите питание и загрузитесь; первый вход `root` / `corcor`, требуется новый пароль.

**Готовый запрос для ИИ-ассистента**

````text
Установи CorBian 0.3.1 на Milk-V Duo S (Sophgo SG2000, 512 МБ) из официального образа SD-карты. Хост: <Windows|Linux|macOS>.
Файлы релиза: CorBian-DuoS-riscv64-sd.img.xz и SHA256SUMS из https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 (SHA-256 SD 33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f).

Правила:
- Никогда не угадывай блочное устройство. Перед записью попроси меня подтвердить устройство всей карты microSD; запись стирает карту.
- Проверь SHA-256 файла .xz по SHA256SUMS до записи и остановись при несовпадении.
- Записывай распакованный сырой образ на всю карту (не в раздел и не копированием файла на отформатированную карту).
- Не прошивай и не изменяй eMMC, boot0/boot1 и загрузчик платы. USB-пакет для eMMC использует отдельную процедуру CviBurn (docs/INSTALL-EMMC.md).
- Первый вход — root / corcor; пароль просрочен и должен быть немедленно изменён при первом входе через консоль или SSH. Не записывай пароли и данные Wi-Fi в скрипты или журналы.
- После входа переведи SSH на аутентификацию только по ключу: добавь мой открытый ключ OpenSSH в /root/.ssh/authorized_keys, создай /etc/ssh/sshd_config.d/20-local.conf с PermitRootLogin prohibit-password, PasswordAuthentication no, KbdInteractiveAuthentication no, выполни `sshd -t && systemctl reload ssh` и сначала проверь вход по ключу во второй сессии. Сохрани пароль root для восстановления через последовательную/локальную консоль.

Шаги:
1. Windows: `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256`, затем запиши через balenaEtcher или Raspberry Pi Imager (при необходимости распакуй .img в 7-Zip). Linux: `sha256sum -c SHA256SUMS --ignore-missing`, найди всю карту через `lsblk`, запиши командой `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=<WHOLE_CARD_DEVICE> bs=4M conv=fsync status=progress && sync`. macOS: `shasum -a 256 -c SHA256SUMS --ignore-missing`, найди всю карту через `diskutil list`, запиши командой `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m`.
2. Вставь карту microSD в Milk-V Duo S и подключи питание USB-C. Не вынимай карту; первая загрузка занимает около минуты.
3. Подключись через USB-C NCM `ssh root@192.168.42.1` (пул DHCP 192.168.42.136-139) или последовательную консоль ttyS0 115200 8N1 (J3: контакт 6 GND, контакт 8 UART0_TX, контакт 10 UART0_RX, 3,3 В; никогда не J4).
4. Войди как root / corcor и задай новый пароль root по запросу. Примени усиление SSH выше. Проверь: `uname -r` (ожидается 7.3.10-corevo-xtheadvector-exp), `findmnt -no SOURCE,FSTYPE,UUID / /boot` (UUID root c0b1a001-0000-4000-8000-000000000001, UUID /boot 4342-3031), `systemctl --failed`, `corbian-doctor` (ожидается 17/17 PASS) и `c906l-ctrl status` (ожидается ok, running 1).

Спрашивай меня перед каждой разрушительной командой и веди меня по физическим шагам. Честно сообщай, что получилось, а что нет.
````

---

*Installation illustration: version-neutral title image for Windows, Linux and macOS hosts targeting the Milk-V Duo S. The image shows a microSD card and does not imply USB-eMMC installation from every host.*
