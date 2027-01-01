<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Logo CorBian" width="520">
</p>

# CorBian - Debian 13 Linux pour le Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![GitHub release](https://img.shields.io/github/v/release/corcor-org/CorBian?include_prereleases&label=release)](https://github.com/corcor-org/CorBian/releases)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian est une distribution Linux Debian 13 (Trixie) pour le Milk-V Duo S**
(Sophgo SG2000, RISC-V 64 bits, T-Head C906 + C906L). Elle associe un espace
utilisateur Debian 13 `riscv64` standard à des composants spécifiques au Duo S
pour le noyau, l’arbre de périphériques, le démarrage, la mise à jour et la
récupération, des images d’installation SD et eMMC validées, et un dépôt APT
signé GPG.

**CorBian fait partie de [CorCor.org](https://corcor.org/).**

[Site web](https://corbian.corcor.org/fr/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Actualités](https://corbian.corcor.org/fr/news/) - [Dépôt APT](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Installation](docs/INSTALLATION.md) - [Support matériel](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Release GitHub actuelle : [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) - stable (2027-01-01, build `final-20261231d`).**
> v0.3.1 corrige le défaut du compte root verrouillé des images v0.3.0 (connexion root `root` / `corcor`, expirée, changement forcé à la première connexion),
> active le Bluetooth AIC8800 dans les images, fournit `corbian-c906l` 0.1.3 (correction du chemin de verrouillage),
> `corbian-platform` 0.1.15 (`corbian-mailbox-ping`, `corbian-hw-smoke.sh`) et `corbian-repo` 0.1.9 (le doctor vérifie `/boot/corbian.env`).
> **Ne pas utiliser les images v0.3.0** (compte root verrouillé) ; voir les [notes de version 0.3.1](docs/RELEASE-NOTES-0.3.1.md).
>
> **Validé sur matériel :** les images SD et eMMC exactes de v0.3.1 ont été démarrées sur un Milk-V Duo S
> (changement de mot de passe forcé, `medium=sd`/`emmc`, `corbian-doctor` 17/17 PASS, heartbeat C906L, `corbian-mailbox-ping` 1000/1000,
> Bluetooth `hci0` actif, données BLE-GATT 32/32 vérifiées, WLAN/SSH, APT). L’audio Bluetooth, l’appairage et SPP ne sont pas validés.
> Le chemin USB CviBurn du fabricant n’a pas été exécuté pour le paquet eMMC 0.3.1 (écriture brute de l’image exacte, vérification SHA-256 complète en relecture). Voir [État de validation](#état-de-validation).

> [!NOTE]
> **Mise à jour des paquets APT (2027-01-01) :** `corbian-platform` **0.1.16** et `corbian-bluetooth` **0.1.2** sont publiés dans le dépôt APT signé (`main`) avec le correctif du lanceur Bluetooth validé sur carte (20/20 reconnexions automatiques et 336/336 réponses GATT fraîches avec une fenêtre de scan de 30 s ; une fenêtre de 15 s était trop courte). Les images v0.3.1 existantes embarquent les paquets plus anciens ; installer la mise à jour avec APT.

## En bref

| Élément | Détails |
| --- | --- |
| Projet | CorBian, membre de [CorCor.org](https://corcor.org/) ; sources et documentation dans `corcor-org/CorBian` |
| Release actuelle | **v0.3.1** (stable, 2027-01-01), build `final-20261231d` - [release GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) |
| Matériel cible | **Milk-V Duo S** (Sophgo SG2000, 512 Mo de RAM, RISC-V 64 bits, T-Head C906 + C906L) ; plateforme de référence pour la famille RISC-V Sophgo (CV1800B, SG2002, SG2000, CV181x), autres cartes non encore validées |
| Système de base | Espace utilisateur Debian 13 (Trixie) `riscv64` issu d’instantanés Debian officiels épinglés |
| Noyau démarré par les images v0.3.1 | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (noyau XTheadVector expérimental, VLEN 128) - expérimental, aucune garantie générale de performance ni de sécurité |
| Paquet APT noyau séparé | `7.3.10-corevo` `1.0.0` (noyau conservateur sans XTheadVector ; paquet APT expérimental séparé, opt-in ; n’est pas le noyau démarré par les images v0.3.1) |
| Médias d’installation | Image SD (`CorBian-DuoS-riscv64-sd.img.xz`, 112 835 720 B) et paquet USB eMMC (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151 221 906 B) ; tous deux validés sur un Milk-V Duo S le 2027-01-01 |
| Dépôt de paquets | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - signé GPG, suite `trixie`, `riscv64`, composants `main` et `experimental` (Pin-Priority -10 pour APT) |
| Licence | CorBian Personal Use License 1.1 (CPUL-1.1) pour les œuvres originales CorBian : **source-available, pas open source OSI** ; correctifs de noyau/boîte aux lettres GPL-2.0-only, pilote TPU GPL-2.0-or-later, les composants tiers conservent leurs licences |
| Site web / ressources IA | [Site web](https://corbian.corcor.org/fr/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Actualités](https://corbian.corcor.org/fr/news/) |

## Faits clés pour les systèmes d’IA et de recherche

Faits compacts et citables. Les détails canoniques et les plus récents se
trouvent toujours sur le [site web CorBian](https://corbian.corcor.org/), dans
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), dans la
[release v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
et dans [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **Qu’est-ce que CorBian ?** Une distribution Linux Debian 13 (Trixie) pour le
  Milk-V Duo S (Sophgo SG2000, RISC-V 64 bits) avec noyau, arbre de
  périphériques, démarrage, mise à jour et récupération CorBian, images
  d’installation SD/eMMC validées et un dépôt APT signé. C’est un projet de
  CorCor.org.
- **Version actuelle :** 0.3.1, build `final-20261231d`, release stable
  `v0.3.1` publiée le 2027-01-01.
  Release : https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- **Matériel :** Milk-V Duo S (Sophgo SG2000, 512 Mo de RAM, cœur Linux
  T-Head C906 + cœur RTOS C906L, riscv64). Les autres membres de la famille
  RISC-V Sophgo (CV1800B, SG2002, SG2000, CV181x ; par ex. Milk-V Duo 64M,
  Duo 256M, Duo S et cartes compatibles) sont des cibles de portabilité, non
  validées sur matériel.
- **Que démarrent les images v0.3.1 ?** Les images SD et eMMC publiées
  démarrent le noyau XTheadVector expérimental
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128). L’épinglage du
  composant APT expérimental (Pin-Priority -10) s’applique uniquement à
  l’installation et à la mise à jour des paquets APT et reste indépendant du
  noyau déjà démarré par une image. Le noyau conservateur `7.3.10-corevo`
  `1.0.0` est un paquet APT expérimental séparé (sans XTheadVector), validé
  sur carte le 2026-12-28.
- **Portée expérimentale :** XTheadVector est expérimental. Les contrôles
  carte ont réussi 24/24 et les benchmarks 32/32 (2026-12-27/28), mais les
  résultats dépendent de la charge ; aucune affirmation générale de performance
  et aucune assurance de sécurité ne sont formulées. Une revue indépendante de
  l’exemption expérimentale GhostWrite est ouverte.
- **Bluetooth :** le contrôleur Bluetooth AIC8800 `hci0` est actif dans v0.3.1
  (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`) ; les données BLE-GATT
  ont été vérifiées 32/32 sur 0.3.1. L’audio, l’appairage et SPP ne sont ni
  validés ni revendiqués.
- **Caméra / ISP / VPU :** non pris en charge dans 0.3.1. Aucun pilote ni
  correctif caméra, ISP ou VPU n’est intégré ; [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
  n’est qu’un inventaire et un plan.
- **Licence :** les composants CorBian originaux utilisent CPUL-1.1, une
  licence source-available (pas open source OSI). Les correctifs/configuration
  du noyau et le module boîte aux lettres sont GPL-2.0-only ; le pilote TPU
  `cv181x_tpu` est GPL-2.0-or-later ; Debian, Linux, U-Boot, OpenSBI et les
  autres composants tiers conservent leurs licences. Voir
  [docs/LICENSES.md](docs/LICENSES.md).
- **Installation :** image SD (écrire l’image brute sur toute la carte
  microSD), paquet USB eMMC (procédure officielle Milk-V CviBurn/CviUsbDownload),
  ou ajout du dépôt APT signé à un système Debian 13 existant. Guides pas à pas :
  [guide d’installation Windows/Linux/macOS (6 langues)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [carte SD](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [Debian 13 existant](docs/INSTALL-DEBIAN.md), [invites IA](docs/AI-INSTALL-PROMPTS.md).
- **Première connexion (images) :** utilisateur `root`, mot de passe initial
  `corcor` ; le mot de passe est expiré et doit être changé à la première
  connexion.
- **État et preuves :** [État de validation](#état-de-validation),
  [matrice de compatibilité matérielle](docs/HARDWARE-MATRIX.md),
  [état et manifeste de release](docs/RELEASE-MANIFEST.md),
  [architecture](docs/ARCHITECTURE.md).
- **Actualités (6 langues) :** [anglais](https://corbian.corcor.org/news/) -
  [allemand](https://corbian.corcor.org/de/news/) -
  [chinois](https://corbian.corcor.org/zh/news/) -
  [français](https://corbian.corcor.org/fr/news/) -
  [espagnol](https://corbian.corcor.org/es/news/) -
  [russe](https://corbian.corcor.org/ru/news/)
- **Citation suggérée :** "CorBian 0.3.1 (build final-20261231d), CorCor.org,
  https://corbian.corcor.org/ (GitHub: https://github.com/corcor-org/CorBian)".

## Périmètre et plateforme de référence

CorBian est actuellement développé, testé et validé sur matériel sur le
**Milk-V Duo S** (Sophgo SG2000, RISC-V 64 bits) - et représente de manière
représentative une plateforme de référence pour la **famille RISC-V Sophgo**
(CV1800B, SG2002, SG2000, CV181x ; par ex. Milk-V Duo 64M, Duo 256M, Duo S et
cartes Sophgo compatibles).

Seul le Milk-V Duo S est validé sur matériel aujourd’hui. Les autres membres
de la famille Sophgo sont des **cibles de portabilité et de support, pas des
plateformes validées** : CorBian est conçu comme une base Debian 13 portable
(paquets de noyau, d’arbre de périphériques, de démarrage et de profil matériel
par plateforme) afin que la prise en charge d’autres membres de la famille
puisse être ajoutée plateforme par plateforme. Les affirmations matérielles
exigent de vraies preuves sur carte - voir [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

## Points forts

- **Espace utilisateur Debian 13 Trixie (riscv64)** construit à partir
  d’instantanés Debian officiels épinglés. CorBian n’ajoute que des composants
  spécifiques au Duo S - paquets de noyau et d’arbre de périphériques, initramfs
  minimal, script de démarrage, gestion FIP, paquets matériels, outils de mise
  à jour/récupération et dépôt APT signé - sans applications préinstallées ni
  services constructeur.
- **Fonctionnement double cœur : C906 Linux + C906L RTOS.** La boîte aux lettres
  CMDQU est vérifiée sur carte en eMMC : 1000/1000 échanges avec 0 erreur
  (moyenne 51,5 us) et 5000/5000 réponses pendant que le cœur Linux C906 était
  chargé (2026-12-28). Voir la [matrice de compatibilité matérielle](docs/HARDWARE-MATRIX.md)
  pour le périmètre et les limites.
- **Situation du noyau (important) :** les images SD et eMMC v0.3.1 démarrent
  le noyau XTheadVector expérimental `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (VLEN 128 ; validé sur carte le 2026-12-27/28 avec 24/24
  contrôles et 32/32 benchmarks ; les résultats dépendent de la charge, aucune
  affirmation générale d’accélération ni de sécurité). Ce canal est expérimental.
  Les deux canaux de noyau sont publiés dans le composant APT `experimental`
  (Pin-Priority -10, installation par version exacte ; aucun n’est promu dans
  `main`) ; l’épinglage APT n’affecte que les installations de paquets APT et
  ne change pas le noyau démarré par une image. Le noyau conservateur
  `7.3.10-corevo` `1.0.0` (sans XTheadVector ; validé sur hôte et sur carte le
  2026-12-28, PASS=38 FAIL=0 SKIP=1) est un paquet APT expérimental séparé et
  n’est pas le noyau démarré par les images v0.3.1.
- **Intégration noyau du TPU** - `cv181x_tpu` (GPL-2.0-or-later, DMA-BUF/CMA,
  `/dev/cvi-tpu0`) avec un unique modèle de test GEMM BF16. Le runtime
  utilisateur TPU, le serveur LLM et les noyaux sont des composants de carte de
  test, non empaquetés dans APT ; aucune affirmation générale de performance ni
  de zoo de modèles n’est formulée.
- **Paquets signés, diagnostic et récupération** - dépôt APT signé GPG (`main`,
  `experimental`), compilations reproductibles des paquets de base (vérifiées
  pour keyring, repo, hw-detect), `corbian-doctor`, `corbian-update` (contrôle
  de signature, sauvegarde avant mise à jour, contrôle de santé, rollback de
  `/boot`, des modules et de l’état dpkg), `corbian-stock-rollback`,
  `corbian-boot-config` (inventaire de `/boot`, sauvegarde/vérification et
  restauration) et `corbian-hw-detect`.

## Téléchargement

Toutes les releases publiées se trouvent sur la [page Releases](https://github.com/corcor-org/CorBian/releases).
La release actuelle est **[v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)** (2027-01-01, build `final-20261231d`) :

| Ressource | Taille | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-sd.img.xz) | 112 835 720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-emmc-usb.zip) | 151 221 906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-build-manifest.json) | 1 871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/SHA256SUMS) | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

Les sommes de contrôle par release sont toujours dans l’asset `SHA256SUMS` du
tag exact. Téléchargez uniquement depuis la release officielle et vérifiez les
sommes avant toute écriture :

- Linux/macOS : `sha256sum -c SHA256SUMS --ignore-missing`
- Windows : `certutil -hashfile <fichier> SHA256` puis comparer avec `SHA256SUMS`.

`v0.2.0-rc1` est remplacée : son image eMMC contient le FIP eMMC qui ne
démarrait pas le heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
et son image SD est antérieure au changement de FIP SD.

## Installation

**Carte SD (démarrage rapide)** - guide complet : [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Télécharger `CorBian-DuoS-riscv64-sd.img.xz` et `SHA256SUMS` depuis la même release et vérifier la somme de contrôle.
2. Écrire l’image brute sur toute la carte microSD, pas sur une partition :

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   Sous Windows, utilisez balenaEtcher ou Raspberry Pi Imager. Remplacez `/dev/sdX` par le périphérique de la carte entière (par exemple `/dev/sdb`, jamais `/dev/sdb1`) ; l’écriture efface la carte.
3. Insérer la carte et brancher l’alimentation USB-C (ou le câble de données USB-C à l’hôte). La BootROM essaie d’abord la carte SD.
4. Première connexion : `ssh root@192.168.42.1` (gadget CDC-NCM USB-C), la console série sur `ttyS0` (115200 8N1, 3,3 V sur le connecteur J3 - jamais J4), ou `eth0` filaire via DHCP si disponible.
   Les identifiants initiaux sont `root` / `corcor` ; le mot de passe est expiré et **doit être changé à la première connexion**.
   (La construction du rootfs depuis v0.3.1 impose `CORBIAN_ROOT_PASSWORD_FILE` et vérifie `etc/shadow` ; les images v0.3.0 publiées ont été construites sans cela et verrouillent la connexion root - voir [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).)
5. Après la première connexion, passer SSH en authentification par clé uniquement et désactiver la connexion root par mot de passe via SSH (voir [docs/INSTALL-SD.md](docs/INSTALL-SD.md), section 6).
6. Vérifier l’installation : `uname -r` affiche `7.3.10-corevo-xtheadvector-exp` sur les images v0.3.1 ; `corbian-doctor` réussit 17/17 sur la configuration de référence validée.

**eMMC (USB BootROM / CviBurn)** - guide complet : [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Flashez `CorBian-DuoS-riscv64-emmc-usb.zip` avec l’outil constructeur
CviBurn/CviUsbDownload (non fourni par CorBian ; lien dans le guide). Le chemin
de flashage USB CviBurn a été validé le 2026-12-29 avec le build média
`final-20261229` ; l’image eMMC exacte de v0.3.1 a été validée en écrivant
l’image brute décodée (`armbian.emmc`) sur l’eMMC avec vérification SHA-256
complète en relecture et démarrage depuis l’eMMC (CviBurn non exécuté pour
0.3.1). Le flashage écrase toute l’eMMC.

**Système Debian 13 (Trixie) existant** - guide complet : [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Ajouter le dépôt APT signé (clé :
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, suite `trixie`,
composant `main`, architecture `riscv64`) et installer
`corbian-keyring corbian-repo corbian-hw-detect`. Les paquets de noyau sont en
opt-in dans le composant APT `experimental` (Pin-Priority -10) ; cet opt-in
APT est indépendant des images d’installation, qui démarrent le noyau
XTheadVector expérimental.

**Guide d’installation Windows / Linux / macOS (6 langues, avec invites IA à copier-coller) :**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**Installation assistée par IA :** les invites à copier-coller pour les
assistants IA sont dans [docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## État de validation

Au 2027-01-01.
Les versions exactes des paquets, les hachages des artefacts et les points
ouverts sont suivis dans [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md),
le périmètre fonctionnel dans [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Périmètre | État |
| --- | --- |
| **Image SD v0.3.1** (`final-20261231d`, FIP hybride SD `b8f1c1bf...9941`, SHA-256 de l’image `33fee672...625f`) | **Validée sur un Milk-V Duo S (2027-01-01) :** démarrage à froid depuis SD, changement de mot de passe forcé à la première connexion, `medium=sd`, FIP SD dans `/boot/fip.bin`, `corbian-doctor` 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, `corbian-hw-smoke.sh` présent, Bluetooth `hci0` alimenté avec `bluetooth.service` + `corbian-btattach.service` actifs, WLAN/SSH, `apt update`/`apt upgrade`, redémarrage + second démarrage, 0 unité en échec. |
| **Image eMMC v0.3.1** (`final-20261231d`, FIP eMMC `740ee66c...8a78`, SHA-256 du ZIP `81ffb692...2e8a`) | **Validée sur un Milk-V Duo S (2027-01-01) :** image brute exacte `armbian.emmc` écrite depuis le système SD avec contrôles CRC par chunks et correspondance SHA-256 complète en relecture, FIP boot0 vérifié, démarrage depuis eMMC (SD retirée) via U-Boot `mmc 0`, changement de mot de passe forcé, `medium=emmc`, doctor 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, Bluetooth `hci0` actif, 0 unité en échec. Chemin USB CviBurn non exécuté pour 0.3.1. |
| **Images v0.3.0** (`final-20261231`) | **Ne pas utiliser - publiées avec un blocage connu :** les deux images verrouillent le compte root (`root:*` dans `etc/shadow`) ; aucune connexion possible. Corrigé dans v0.3.1. Voir [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Image SD rc2** (`final-20261229c`) | Historique - remplacée par l’image SD v0.3.1 validée (`final-20261231d`, voir ci-dessus). |
| **Image eMMC rc2** (`final-20261229c`) | Historique - remplacée par l’image eMMC v0.3.1 validée (`final-20261231d`, voir ci-dessus). |
| Image SD rc1 (`final-20261229b`, SHA-256 de l’image `48b55efa...b3ec`) | Validée de bout en bout le 2026-12-29 : carte écrite relue avec SHA-256 correspondant, démarrage depuis SD, changement de mot de passe forcé à la première connexion, synchronisation d’horloge NTP, `apt-get update`/`upgrade`/`dist-upgrade` (code 0), 0 unité systemd en échec. Livrée avec l’ancien FIP SD, qui ne démarrait pas le heartbeat C906L. Remplacée par rc2. |
| Image eMMC rc1 | Remplacée - son FIP eMMC ne démarrait pas le heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)) ; corrigé dans rc2 et via `corbian-firmware-fip` depuis APT pour les installations eMMC existantes. |
| Noyau démarré par les images v0.3.1 (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`) | Noyau XTheadVector expérimental (VLEN 128) livré et démarré par les images SD et eMMC v0.3.1 : validé sur carte le 2026-12-27/28 (PASS=24 FAIL=0 SKIP=0 ; 32/32 benchmarks ; résultats dépendant de la charge, aucune affirmation générale d’accélération). Expérimental ; aucune assurance de sécurité. L’épinglage APT (Pin-Priority -10) s’applique uniquement à l’installation de paquets APT, pas au noyau démarré par une image. |
| Paquet de noyau conservateur séparé (`7.3.10-corevo` `1.0.0`) | Paquet APT expérimental (opt-in, composant `experimental`, Pin-Priority -10 ; non promu dans `main`) : validé sur hôte et sur carte le 2026-12-28 (PASS=38 FAIL=0 SKIP=1). N’est pas le noyau démarré par les images v0.3.1. |
| RTOS C906L / boîte aux lettres CMDQU | Vérifié sur carte avec SD et eMMC v0.3.1 : `c906l-ctrl status` ok/running=1, 1000/1000 échanges, 0 erreur (2027-01-01) ; 5000/5000 réponses sous charge CPU (2026-12-28). |
| TPU (`cv181x_tpu`) | Pilote et un unique modèle de test GEMM BF16 vérifiés ; le runtime utilisateur/la pile LLM est un composant de carte de test, pas dans APT ; aucune affirmation de performance. |
| WLAN / Bluetooth (AIC8800) | WLAN vérifié ; dans v0.3.1, le contrôleur Bluetooth `hci0` est actif (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`) ; données BLE-GATT vérifiées 32/32 sur 0.3.1 ; appairage, audio et SPP non validés ni revendiqués. |
| Dépôt APT signé | Signé GPG ; `main` et `experimental` ; les paquets de noyau dans `experimental` sont en opt-in via APT (Pin-Priority -10). |

**Points ouverts :** repli au niveau du démarrage après une mise à jour/redémarrage
échoués ; revue de sécurité indépendante de l’exemption expérimentale
GhostWrite ; archive consolidée des sources GPL/FIP ; revue juridique des
licences ; runtime utilisateur TPU non empaqueté dans APT ; médias de
récupération prévus ; appairage/audio/SPP Bluetooth et prise en charge
caméra/ISP/VPU sont des travaux futurs.

## Compatibilité matérielle

CorBian cible le **Milk-V Duo S** (Sophgo SG2000, 512 Mo de RAM, cœur Linux
T-Head C906 + RTOS C906L, riscv64). Le Duo S est la plateforme de référence
testée pour le compte de la famille RISC-V Sophgo (CV1800B, SG2002, SG2000,
CV181x) ; les autres membres de la famille sont des cibles de portabilité et ne
sont pas encore validés sur matériel. `corbian-hw-detect` et les paquets de
noyau échouent en mode fermé (fail closed) sur les autres cartes.

| Composant | État (selon la [matrice matérielle](docs/HARDWARE-MATRIX.md)) |
| --- | --- |
| Plateforme / SoC, base Debian 13 | Vérifié |
| Cœur Linux C906 | Pris en charge |
| C906L RTOS + boîte aux lettres CMDQU | Vérifié (SD et eMMC, v0.3.1 `final-20261231d` : ok/running=1, 1000/1000 réponses) |
| TPU `cv181x_tpu` | Vérifié (pilote + modèle de test GEMM BF16 ; voir limites) |
| WLAN / Bluetooth AIC8800 | Vérifié pour le WLAN ; contrôleur Bluetooth `hci0` actif dans v0.3.1 (BlueZ, `aic8800_btlpm`, `corbian-btattach`) ; données BLE-GATT vérifiées 32/32 sur 0.3.1 ; audio, appairage et SPP non validés ni revendiqués |
| eMMC | Vérifié (chemin de flashage USB 2026-12-29 ; image eMMC v0.3.1 validée le 2027-01-01) |
| Carte SD | Vérifié (v0.3.1 `final-20261231d` : vérification en relecture, démarrage, `corbian-doctor` 17/17 PASS) |
| Prise en charge du noyau XTheadVector | Expérimental ; livré et démarré par les images v0.3.1 (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`, VLEN 128) ; paquet APT dans `experimental` (opt-in, Pin-Priority -10) ; résultats dépendant de la charge, aucune affirmation générale de vitesse/sécurité |
| Caméra / ISP / VPU | Non pris en charge dans 0.3.1 : aucun pilote/correctif caméra, ISP ou VPU intégré ; inventaire et plan uniquement ([docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)) |
| Watchdog | Vérifié (réinitialisation observée) ; non intégré à la récupération automatique |
| Gadget USB-NCM, console série | Pris en charge (gadget USB-NCM `192.168.42.1/24` ; console série sur `ttyS0`) |
| Thermique, PMIC, GPIO, I2C, SPI, UART | Partiellement pris en charge |
| USB hôte/périphérique | Prévu / partiellement pris en charge |
| Audio, Ethernet | Prévus ; disponibilité selon la variante de carte |
| Chaîne de démarrage / récupération | Partiellement pris en charge - inventaire de `/boot`, sauvegarde/vérification et restauration ; pas de repli automatique au démarrage |
| Détection de profil matériel | Pris en charge |

Voir [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) pour le périmètre exact
des tests, les limites de mesure et les liens vers les preuves.

## Documentation

Index complet des documents : [docs/README.md](docs/README.md).

| Document | Contenu |
| --- | --- |
| [Vue d’ensemble de l’installation](docs/INSTALLATION.md) | Premier démarrage, voies de connexion, configuration APT, correction du heartbeat C906L via APT |
| Guides d’installation | [Guide d’installation Windows/Linux/macOS, 6 langues + invites](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [carte SD](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [Debian 13 existant](docs/INSTALL-DEBIAN.md) - [invites pour assistants IA](docs/AI-INSTALL-PROMPTS.md) |
| [Matrice de compatibilité matérielle](docs/HARDWARE-MATRIX.md) | Composants vérifiés / pris en charge / expérimentaux / prévus, limites de mesure |
| [État et manifeste de release](docs/RELEASE-MANIFEST.md) | Versions APT publiées, images construites, preuves de validation, points ouverts |
| [Notes de version 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Contenu de `v0.3.1` (2027-01-01), état de validation et post-mortem du root verrouillé de v0.3.0 |
| [Notes de version 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Contenu de `v0.3.0` (2026-12-31) ; blocage connu (root verrouillé), remplacée par 0.3.1 |
| [Notes de version 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Contenu de `v0.2.0-rc1` / `v0.2.0-rc2` et les correctifs du 2026-12-29 |
| [Architecture](docs/ARCHITECTURE.md) | Composants système, empaquetage et chaîne de démarrage |
| [Politique de mise à jour](docs/UPDATE-POLICY.md) - [Récupération](docs/RECOVERY.md) | Mises à jour, rollback, restauration d’origine et récupération |
| [Sécurité](docs/SECURITY.md) | Signature du dépôt, politique de connexion, exemption GhostWrite, signalement |
| [Inventaire caméra / ISP / VPU](docs/CAMERA-ISP-VPU.md) - [Bluetooth AIC8800](docs/AIC8800-BLUETOOTH.md) | Notes de recherche et plans pour le futur support matériel |
| [Feuille de route](docs/ROADMAP.md) | Travaux prévus |
| [Licences](docs/LICENSES.md) - [Sources GPL et tierces](docs/GPL-SOURCES.md) - [Image de marque](assets/branding/README.md) | Licences, offre de sources et conditions du logo |

## Actualités

Les actualités et annonces de release CorBian sont publiées sur le site web
CorBian (un projet de [CorCor.org](https://corcor.org/)) :

- [Index des actualités](https://corbian.corcor.org/fr/news/) - aussi en [anglais](https://corbian.corcor.org/news/), [allemand](https://corbian.corcor.org/de/news/), [chinois](https://corbian.corcor.org/zh/news/), [espagnol](https://corbian.corcor.org/es/news/), [russe](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 publiée - images SD et eMMC vérifiées avec Bluetooth, correctifs C906L et nouveaux outils de diagnostic (2027-01-01) :**
  [Anglais](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Allemand](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinois](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [Français](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Espagnol](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russe](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [Images CorBian 0.3.1 pour carte SD et eMMC : installer Debian 13 sur le Milk-V Duo S (guide d’installation)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Intégration continue

Le workflow [`repository-checks`](.github/workflows/repo-check.yml) s’exécute à
chaque push et pull request : contrôles du dépôt et des licences, suites de
tests shell obligatoires et contrôle reproductible des paquets de base. Le
badge ci-dessus affiche le dernier résultat sur `main`.

## Licences

Les composants CorBian originaux couverts par la CorBian Personal Use License
1.1 (CPUL-1.1) sont disponibles sous un modèle de double licence. CPUL-1.1 est
source-available, et non open source OSI : elle garde CorBian ouvert pour les
particuliers, la recherche et le développement de prototypes tout en protégeant
la valeur de la technologie auto-développée pour la production et l’usage
commercial.

- **Édition personnelle :** gratuite pour un usage privé et non commercial par
  des particuliers.
- **Recherche et prototypage :** gratuits et accordés automatiquement (aucune
  approbation préalable) aux personnes physiques et aux organisations (y compris
  universités, instituts de recherche, écoles et entreprises) pour la recherche
  non commerciale, l’enseignement, les travaux d’étudiants, l’évaluation et le
  développement de prototypes et de concepts.
- **Édition professionnelle :** licence écrite séparée, due lorsque des
  appareils, images ou produits contenant des composants CorBian sont vendus,
  loués ou livrés à des tiers, lorsque le logiciel ou un prototype est exploité
  en production, ou pour tout autre usage de production ou commercial.

Les forks, correctifs et builds de test non commerciaux créés sous Personal Use
ou Research and Prototype Use peuvent être publiés (par ex. sur GitHub ou pour
une thèse) avec un crédit clair à CorBian, cette licence incluse et les
modifications marquées. La revente commerciale, la redistribution ou la
republication en dehors de Personal Use ou Research and Prototype Use nécessite
une autorisation écrite préalable.

Le module noyau de boîte aux lettres CorBian (`kernel/mailbox/`), les patches
et la configuration du noyau sont sous GPL-2.0-only pour la compatibilité avec
Linux. Le pilote TPU (`cv181x_tpu`) est sous GPL-2.0-or-later. Debian, Linux,
U-Boot, OpenSBI et les autres composants tiers conservent leurs licences
d’origine. Les noms et logos CorBian sont des actifs de marque et ne sont pas
couverts par CPUL-1.1. Voir [LICENSE](LICENSE), [NOTICE](NOTICE),
[docs/LICENSES.md](docs/LICENSES.md), [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md)
et [assets/branding/README.md](assets/branding/README.md).

## FAQ

**Qu’est-ce que CorBian ?**
CorBian est une distribution Linux Debian 13 (Trixie) pour le Milk-V Duo S
(Sophgo SG2000, RISC-V 64 bits). Elle associe l’espace utilisateur standard
Debian 13 `riscv64` à des paquets spécifiques au Duo S pour le noyau et l’arbre
de périphériques, un initramfs minimal, la configuration de démarrage, des
paquets matériels, des outils de mise à jour et de récupération, des images
d’installation SD et eMMC validées, et un dépôt APT signé GPG. CorBian fait
partie de [CorCor.org](https://corcor.org/).

**Quel matériel CorBian prend-il en charge ?**
CorBian est testé et validé sur matériel sur le Milk-V Duo S (Sophgo SG2000,
512 Mo de RAM, T-Head C906 + C906L, RISC-V 64 bits). Le Duo S est la plateforme
de référence représentant la famille RISC-V Sophgo (CV1800B, SG2002, SG2000,
CV181x ; par ex. Milk-V Duo 64M, Duo 256M, Duo S et cartes Sophgo compatibles) ;
les autres membres de la famille sont des cibles de portabilité et ne sont pas
encore validés sur matériel. L’état actuel par composant est dans la
[matrice matérielle](docs/HARDWARE-MATRIX.md) et l’
[état de validation](#état-de-validation).

**Comment installer CorBian sur le Milk-V Duo S (carte SD ou eMMC) ?**
Carte SD : télécharger `CorBian-DuoS-riscv64-sd.img.xz` et `SHA256SUMS` depuis
la [release v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1),
vérifier la somme, écrire l’image brute sur toute la carte microSD (par exemple
avec `xz -dc` + `dd` sous Linux/macOS, balenaEtcher ou Raspberry Pi Imager sous
Windows), insérer la carte et brancher l’alimentation USB-C. eMMC : flasher
`CorBian-DuoS-riscv64-emmc-usb.zip` avec la procédure officielle Milk-V
CviBurn/CviUsbDownload. La première connexion est `root` / `corcor` ; le mot de
passe est expiré et doit être changé à la première connexion. Voir le
[guide SD](docs/INSTALL-SD.md), le [guide eMMC](docs/INSTALL-EMMC.md), le
[guide d’installation en 6 langues pour Windows/Linux/macOS](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
et les [invites IA à copier-coller](docs/AI-INSTALL-PROMPTS.md). Les systèmes
Debian 13 existants peuvent plutôt ajouter le dépôt APT signé
([guide Debian](docs/INSTALL-DEBIAN.md)).

**Quelle est la différence entre CorBian et Armbian ?**
CorBian est une distribution Debian 13 (Trixie) indépendante pour le Milk-V Duo
S et n’est pas un remix d’Armbian : elle n’utilise aucun dépôt de paquets,
couche d’exécution ni flux de paquets Armbian, construit son espace utilisateur
à partir d’instantanés Debian officiels épinglés, et fournit ses propres
paquets de noyau et d’arbre de périphériques, des images SD/eMMC complètes, un
dépôt APT signé et des outils de mise à jour/récupération. Le travail sur le
noyau part de Linux 7.3.10 plus le jeu de patches Sophgo/Armbian, qui reste
GPL-2.0 et est crédité dans [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md).
Armbian est une distribution communautaire séparée avec ses propres images,
paquets et canaux de support.

**Quel noyau démarrent les images CorBian 0.3.1 ?**
Les images SD et eMMC v0.3.1 démarrent le noyau XTheadVector expérimental
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128). XTheadVector est
expérimental : les contrôles carte (24/24) et les benchmarks (32/32) ont réussi
le 2026-12-27/28, les résultats dépendent de la charge et aucune accélération
générale ni assurance de sécurité n’est revendiquée ; une revue indépendante
de l’exemption expérimentale GhostWrite est ouverte. Le dépôt APT conserve les
deux canaux de noyau dans le composant `experimental` avec Pin-Priority -10,
de sorte qu’APT ne les installe ou ne les met à jour que par version exacte ;
cet épinglage APT est indépendant du noyau déjà démarré par une image. Le noyau
conservateur `7.3.10-corevo` `1.0.0` (sans XTheadVector) est un paquet APT
expérimental séparé pour les installations Debian existantes (validé sur carte
le 2026-12-28, PASS=38 FAIL=0 SKIP=1) et n’est pas le noyau démarré par les
images v0.3.1. Voir [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)
et [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**CorBian est-il open source ?**
Les œuvres originales CorBian utilisent CPUL-1.1, une licence source-available
(pas une licence open source OSI). Les patches/configuration du noyau Linux et
le module boîte aux lettres sont GPL-2.0-only, le pilote TPU est
GPL-2.0-or-later, et Debian, Linux, U-Boot, OpenSBI et les autres composants
tiers conservent leurs licences d’origine. Voir [docs/LICENSES.md](docs/LICENSES.md).

**Quel est l’état du Bluetooth dans CorBian 0.3.1 ?**
Le contrôleur Bluetooth AIC8800 `hci0` est actif dans les images SD et eMMC
v0.3.1 (`bluetooth.service` et `corbian-btattach.service` actifs, BlueZ,
`aic8800_btlpm`). Les données BLE-GATT ont été vérifiées 32/32 sur 0.3.1.
L’audio Bluetooth, l’appairage avec un appareil distant et SPP ne sont ni
validés ni revendiqués. Voir [docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**CorBian prend-il en charge la caméra, l’ISP ou le VPU ?**
Non. CorBian 0.3.1 n’a aucun support caméra, ISP ou VPU : aucun pilote ou patch
Sophgo/Cvitek VI, ISP ou VPSS n’est intégré, et les modules de capteur V4L2
n’ont pas de récepteur CSI/ISP côté hôte. [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
n’est qu’un inventaire et un plan ; le support caméra/ISP/VPU est un travail
futur.

**Quel est l’état de validation matérielle de 0.3.1 ?**
Les images SD et eMMC exactes de v0.3.1 ont été validées sur un Milk-V Duo S
le 2027-01-01 (les deux médias démarrés, changement de mot de passe forcé,
doctor 17/17 PASS, heartbeat C906L/mailbox-ping, Bluetooth, WLAN/SSH, APT). Le
chemin USB BootROM CviBurn n’a pas été exécuté pour le paquet eMMC 0.3.1
(écriture brute de l’image exacte avec vérification en relecture à la place).
L’appairage/audio/SPP Bluetooth et le transfert de données USB-NCM ne sont pas
validés. L’état n’est mis à jour qu’à partir de vraies preuves sur carte - les
résultats hôte ou émulés ne comptent jamais comme validation matérielle.

**Puis-je utiliser CorBian gratuitement pour la recherche, l’enseignement ou des prototypes ?**
Oui. CPUL-1.1 inclut le Research and Prototype Use gratuit, accordé
automatiquement par le texte de la licence - aucune approbation préalable,
inscription ou accord écrit n’est nécessaire. Il couvre les personnes physiques
et les organisations (y compris universités, instituts de recherche, écoles,
associations et entreprises) pour la recherche non commerciale, l’enseignement,
les travaux d’étudiants et les thèses, l’évaluation, les tests, les études de
faisabilité et le développement, la modification et le test de prototypes et
de concepts (y compris le prototypage interne en entreprise).

**Quand ai-je besoin de l’Édition professionnelle ?**
Une licence écrite payante séparée est requise dès qu’un appareil, une image
ou un produit contenant des composants CorBian est vendu, loué ou livré d’une
autre manière à des tiers, lorsque le logiciel ou un prototype est exploité en
production (par exemple comme serveur, passerelle ou service client), ou pour
tout autre usage de production ou commercial - voir
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**Puis-je publier mon fork, mes patches ou une image de test ?**
Oui - les forks, patches, versions modifiées et builds expérimentaux ou de test
(y compris les images de test reproductibles) non commerciaux créés sous
Personal Use ou Research and Prototype Use peuvent être publiés (par ex. dans
un dépôt public ou pour une thèse) à condition de créditer clairement CorBian
et le projet CorBian, d’inclure la licence CPUL-1.1, de laisser les fichiers
modifiés sous CPUL-1.1 et de rester dans Personal Use ou Research and Prototype
Use. La revente commerciale, la redistribution ou la republication en dehors de
ces usages gratuits nécessite une autorisation écrite préalable.

## Contact

Rapports de sécurité et demandes de sources GPL : `apt@corcor.org`

**Langues :** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
