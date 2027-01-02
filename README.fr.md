<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Logo CorBian" width="520">
</p>

# CorBian - Debian 13 Linux pour le Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![release: RISC-V v0.4.0](https://img.shields.io/badge/release-RISC--V%20v0.4.0-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
[![release: ARM64 v0.3.1-arm64](https://img.shields.io/badge/release-ARM64%20v0.3.1--arm64-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian est une distribution Linux Debian 13 (Trixie) pour le Milk-V Duo S**
(Sophgo SG2000). Elle prend en charge les deux architectures CPU de la carte :
**RISC-V 64 bits** (T-Head C906 + C906L) et **ARM64** (Cortex-A53). CorBian
associe un espace utilisateur Debian 13 standard (`riscv64` ou `arm64`) à des
composants spécifiques au Duo S pour le noyau, l'arbre de périphériques, le
démarrage, la mise à jour et la récupération, des images d'installation SD et
eMMC validées, et un dépôt APT multi-architectures signé GPG.

**CorBian fait partie de [CorCor.org](https://corcor.org/).**

[Site web](https://corbian.corcor.org/fr/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Actualités](https://corbian.corcor.org/fr/news/) - [Dépôt APT](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Installation](docs/INSTALLATION.md) - [Support matériel](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Releases GitHub actuelles (toutes deux publiées le 2027-01-02) :**
>
> - **[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) - RISC-V (`riscv64`)** : build `0.4.0-candidate-20270102`, noyau `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, canal expérimental ; inclut les modules caméra SG2000 ; l'Image du noyau est identique octet pour octet à `1.0.0~exp2` plus les modules caméra). Assets : image SD, paquet USB eMMC, manifeste de build et `SHA256SUMS`.
> - **[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) - ARM64 (`arm64`)** : build `arm64-full` (Run6), noyau Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` pour Cortex-A53. Assets : image SD, paquet USB eMMC, manifeste de build et `SHA256SUMS`.
>
> **Validé sur matériel (Milk-V Duo S, 2027-01-02, les deux releases) :** les images SD et eMMC exactes ont été écrites, relues (SHA-256 identique) et démarrées ; changement forcé du mot de passe root à la première connexion ; `corbian-doctor` 17/17 PASS ; cœur RTOS C906L en fonctionnement (RISC-V : `c906l-ctrl` ok/running=1 ; ARM64 : mailbox v2 1000/1000, moyenne 13,8 µs) ; WLAN, NTP et `apt-get update` (code de sortie 0) ; redémarrage PASS. Détails et limites dans [État de validation](#état-de-validation).
>
> Le release RISC-V précédent [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) (2027-01-01, build `final-20261231d`) reste disponible comme **release historique**. **Ne pas utiliser les images v0.3.0** (compte root verrouillé) ; voir les [notes de version 0.3.1](docs/RELEASE-NOTES-0.3.1.md).

> [!NOTE]
> **État des paquets APT (2027-01-02) :** le dépôt APT signé sur https://corbian.corcor.org/apt/ est **multi-arch (`riscv64` + `arm64`)**, suite `trixie`, composants `main` et `experimental`. `main` contient actuellement `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) et 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 et `corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1 et `corbian-8051` 0.2.1 (`riscv64`/`arm64`, paquet Stage 1 séparé). `experimental` contient les paquets caméra et noyau listés dans [État de validation](#état-de-validation) ; son Pin-Priority -10 ne s'applique qu'aux installations APT. Les images d'installation existantes embarquent les versions de paquets en vigueur à leur date de build ; mettez-les à jour avec APT.

## En bref

| Élément | Détails |
| --- | --- |
| Projet | CorBian, partie de [CorCor.org](https://corcor.org/) ; code et documentation dans `corcor-org/CorBian`, une seule branche `main` |
| Releases actuelles | **v0.4.0** (RISC-V, 2027-01-02, build `0.4.0-candidate-20270102`) - [release GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) ; **v0.3.1-arm64** (ARM64, 2027-01-02, build `arm64-full` / Run6) - [release GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) ; le précédent v0.3.1 (RISC-V, 2027-01-01) est un release historique |
| Matériel cible | **Milk-V Duo S** (Sophgo SG2000, 512 Mo de RAM) - RISC-V 64 bits (T-Head C906 + C906L) **et** ARM64 (Cortex-A53) ; validé uniquement sur le Milk-V Duo S ; les autres puces/cartes Sophgo (CV1800B, SG2002, SG2000, CV181x) sont des cibles de portabilité, non validées |
| Système de base | Espace utilisateur Debian 13 (Trixie) pour `riscv64` et `arm64` à partir d'instantanés officiels Debian épinglés |
| Noyau des images v0.4.0 (RISC-V) | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (noyau XTheadVector expérimental, VLEN 128, inclut les modules caméra SG2000 ; Image identique octet pour octet à `1.0.0~exp2` plus les modules caméra) - expérimental, aucune affirmation générale de vitesse ou de sécurité |
| Noyau des images v0.3.1-arm64 | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53) |
| Supports d'installation (RISC-V v0.4.0) | Image SD (`CorBian-DuoS-riscv64-sd.img.xz`, 113 041 328 B) et paquet USB eMMC (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151 601 765 B) ; tous deux validés sur un Milk-V Duo S le 2027-01-02 |
| Supports d'installation (ARM64 v0.3.1-arm64) | Image SD (`CorBian-DuoS-arm64-sd.img.xz`, 97 005 748 B) et paquet USB eMMC (`CorBian-DuoS-arm64-emmc-usb.zip`, 143 150 280 B) ; tous deux validés sur un Milk-V Duo S le 2027-01-02 |
| Dépôt de paquets | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - signé GPG, suite `trixie`, multi-arch (`riscv64` + `arm64`), composants `main` et `experimental` (Pin-Priority -10 pour les installations APT uniquement) ; empreinte du keyring `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F` |
| Licence | CorBian Personal Use License 1.1 (CPUL-1.1) pour les œuvres originales CorBian : **source-available, pas open source OSI** ; patches/mailbox du noyau GPL-2.0-only, pilote TPU `cv181x_tpu` GPL-2.0-or-later, runtime TPU 1.4.0 GPL-2.0, modules/outils caméra ARM64 GPL-2.0-only le cas échéant, firmware AIC8800 selon les conditions du fournisseur, paquets Debian sous leurs propres licences |
| Site web / ressources IA | [Site web](https://corbian.corcor.org/fr/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Actualités](https://corbian.corcor.org/fr/news/) |

## Faits clés pour les systèmes d'IA et de recherche

Faits compacts et citables. Les détails canoniques et les plus récents se
trouvent toujours sur le [site web CorBian](https://corbian.corcor.org/fr/),
dans [llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), dans le
[release v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) /
[release v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
et dans [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **Qu'est-ce que CorBian ?** Une distribution Linux Debian 13 (Trixie) pour
  le Milk-V Duo S (Sophgo SG2000) prenant en charge deux architectures CPU :
  RISC-V 64 bits (cœur Linux T-Head C906 + cœur RTOS C906L) et ARM64
  (Cortex-A53). Elle fournit des paquets CorBian de noyau, d'arbre de
  périphériques, de démarrage, de mise à jour et de récupération, des images
  d'installation SD/eMMC validées et un dépôt APT multi-architectures signé.
  C'est un projet de CorCor.org.
- **Versions actuelles (2027-01-02) :** RISC-V `0.4.0`, build
  `0.4.0-candidate-20270102`, release `v0.4.0`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) ; ARM64
  `0.3.1-arm64`, build `arm64-full` (Run6), release `v0.3.1-arm64`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64). Le
  release RISC-V précédent `v0.3.1` (2027-01-01, build `final-20261231d`)
  reste disponible comme release historique.
- **Matériel :** Milk-V Duo S (Sophgo SG2000, 512 Mo de RAM ; RISC-V T-Head
  C906 + C906L et ARM64 Cortex-A53). Seul le Milk-V Duo S est validé sur
  matériel ; les autres puces/cartes Sophgo (CV1800B, SG2002, SG2000, CV181x ;
  p. ex. Milk-V Duo 64M, Duo 256M) sont des cibles de portabilité, non
  validées.
- **Quel noyau les images v0.4.0 RISC-V démarrent-elles ?** Le noyau
  XTheadVector expérimental `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`
  (VLEN 128, inclut les modules caméra SG2000 ; l'Image du noyau est
  identique octet pour octet à `1.0.0~exp2` plus les modules caméra). Les
  paquets de noyau `1.0.0~exp2` et `1.0.0~exp3` de ce canal et
  `7.3.10-corevo` `1.0.0` + `1.0.1` sont dans le composant APT `experimental`
  (Pin-Priority -10 ; s'applique uniquement aux installations APT).
  XTheadVector est expérimental : vérifications carte 24/24 et benchmarks
  32/32 réussis (2026-12-27/28), résultats dépendants de la charge ; aucune
  affirmation générale de performance ni assurance de sécurité.
- **Quel noyau l'image v0.3.1-arm64 démarre-t-elle ?** Le noyau Linux 7.3.10
  arm64 `7.3.10-corevo-arm64` `1.0.1` pour Cortex-A53 ; le paquet de noyau
  arm64 correspondant est dans le composant APT `experimental`.
- **Caméra (expérimental) :** les images RISC-V v0.4.0 incluent
  `corbian-camera` 0.1.0 et `corbian-camera-diag` 0.1.0 (APT `experimental`) ;
  l'overlay `ov5647-j2.dtbo` est optionnel et n'est pas activé par défaut dans
  `/boot/corbian.env` ; une première image RAW 640x480 a été capturée sur
  matériel. ARM64 v0.3.1-arm64 : OV5647 MIPI RAW 640x480 vérifié ; l'overlay
  n'est pas activé par défaut. La qualité d'image/calibration et les tests de
  stress restent ouverts sur les deux architectures.
- **Bluetooth / WLAN (AIC8800) :** RISC-V v0.4.0 : `hci0` est soft-bloqué
  uniquement au tout premier démarrage ; `rfkill unblock bluetooth` le passe
  en UP RUNNING et cela persiste après redémarrage ; appairage BLE, audio et
  SPP non testés. ARM64 v0.3.1-arm64 : `wlan0` et `hci0` UP RUNNING ;
  `corbian-btattach` peut nécessiter une nouvelle tentative au premier
  démarrage ; le Wi-Fi n'est pas préconfiguré ; appairage BLE et audio
  ouverts.
- **Dépôt APT :** https://corbian.corcor.org/apt/ - multi-arch
  (`riscv64` + `arm64`), suite `trixie`, composants `main` et `experimental` ;
  empreinte du keyring `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`. `main`
  actuel : `corbian-repo` 0.1.10, `corbian-platform` 0.1.16
  (`riscv64`/`all`) / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2,
  `corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 +
  `corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2,
  `corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0,
  `corbian-hw-detect` 0.1.1, `corbian-8051` 0.2.1 (`riscv64`/`arm64`, paquet
  Stage 1 séparé). `experimental` (`riscv64`) : `corbian-camera`
  0.1.0, `corbian-camera-diag` 0.1.0, `7.3.10-corevo-xtheadvector-exp`
  `linux-image`/`dtb` 1.0.0~exp2 + 1.0.0~exp3, `7.3.10-corevo`
  `linux-image`/`dtb` 1.0.0 + 1.0.1. `experimental` (`arm64`) :
  `corbian-c906l` 0.1.4, `7.3.10-corevo-arm64` `linux-image`/`dtb` 1.0.1.
- **Structure du code :** une seule branche GitHub `main` ; les sources
  RISC-V sont à la racine du dépôt ([riscv/README.md](riscv/README.md)), les
  sources ARM64 sous `arm64/` (`arm64/install/`, `arm64/camera/`) et les
  sources du pilote/firmware 8051 sous `8051/` (Stage 1, publiées, packaging
  sous `8051/packaging/`, installable comme `corbian-8051` 0.2.1 depuis APT
  `main`) ; voir
  [docs/REPOSITORY-LAYOUT.md](docs/REPOSITORY-LAYOUT.md) et
  [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md). L'ancienne
  branche `arm64` a été fusionnée dans `main` et supprimée le 2027-01-02.
- **Licence :** les composants originaux CorBian utilisent CPUL-1.1, une
  licence source-available (pas open source OSI). Les patches/configuration
  du noyau et le module mailbox sont GPL-2.0-only ; le pilote TPU `cv181x_tpu`
  est GPL-2.0-or-later ; le runtime TPU 1.4.0 est GPL-2.0 ; les modules/outils
  caméra ARM64 sont GPL-2.0-only le cas échéant ; le firmware AIC8800 est
  soumis aux conditions du fournisseur ; les paquets Debian conservent leurs
  propres licences. Voir [docs/LICENSES.md](docs/LICENSES.md).
- **Installation :** image SD (écrire l'image brute sur la carte microSD
  entière), paquet USB eMMC (voie officielle Milk-V CviBurn/CviUsbDownload),
  ou ajouter le dépôt APT signé à un système Debian 13 existant. Guides
  pas-à-pas :
  [Guide d'installation Windows/Linux/macOS (6 langues)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [carte SD](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [Debian 13 existant](docs/INSTALL-DEBIAN.md), [prompts IA](docs/AI-INSTALL-PROMPTS.md).
- **Première connexion (images) :** utilisateur `root`, mot de passe initial
  `corcor` ; le mot de passe est expiré et doit être changé à la première
  connexion. Aucun identifiant Wi-Fi n'est préinstallé. L'horloge démarre
  décalée ; laissez NTP se synchroniser avant `apt-get update`.
- **État et preuves :** [État de validation](#état-de-validation),
  [Matrice de compatibilité matérielle](docs/HARDWARE-MATRIX.md),
  [État et manifeste du release](docs/RELEASE-MANIFEST.md),
  [État ARM64](docs/ARM64-STATUS-20270102.md),
  [Architecture](docs/ARCHITECTURE.md).
- **Actualités (6 langues) :** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinese](https://corbian.corcor.org/zh/news/) -
  [French](https://corbian.corcor.org/fr/news/) -
  [Spanish](https://corbian.corcor.org/es/news/) -
  [Russian](https://corbian.corcor.org/ru/news/)
- **Citation suggérée :** « CorBian 0.4.0 (RISC-V, build
  0.4.0-candidate-20270102) et 0.3.1-arm64 (ARM64, build arm64-full),
  CorCor.org, 2027-01-02, https://corbian.corcor.org/ (GitHub :
  https://github.com/corcor-org/CorBian) ».

## Périmètre et plateforme de référence

CorBian est développé, testé et validé sur matériel sur le **Milk-V Duo S**
(Sophgo SG2000, 512 Mo de RAM), sur ses deux architectures CPU :

- **RISC-V 64 bits :** cœur Linux T-Head C906 + cœur RTOS C906L (`riscv64`).
- **ARM64 :** Cortex-A53 (`arm64`).

Seul le Milk-V Duo S est validé sur matériel aujourd'hui. Les autres puces et
cartes Sophgo (CV1800B, SG2002, SG2000, CV181x ; p. ex. Milk-V Duo 64M,
Duo 256M) sont des **cibles de portabilité et de support, pas des plateformes
validées** : CorBian est conçu comme une base Debian 13 portable (paquets de
noyau, d'arbre de périphériques, de démarrage et de profil matériel par
plateforme) afin d'ajouter le support d'autres membres de la famille
plateforme par plateforme. Les affirmations matérielles exigent de véritables
preuves sur carte - voir [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)
et [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Points forts

- **Espace utilisateur Debian 13 Trixie (riscv64 et arm64)** construit à
  partir d'instantanés officiels Debian épinglés. CorBian n'ajoute que des
  composants spécifiques au Duo S - paquets de noyau et d'arbre de
  périphériques, initramfs minimal, script de démarrage, gestion des FIP,
  paquets matériels, outils de mise à jour/récupération et dépôt APT
  multi-architectures signé - sans applications préinstallées ni services du
  fournisseur.
- **Deux architectures sur une carte :** RISC-V (`riscv64`, C906 + C906L) et
  ARM64 (`arm64`, Cortex-A53) sont construits depuis l'unique branche `main`
  (sources RISC-V à la racine, sources ARM64 sous `arm64/`) et publiés en
  releases distinctes par architecture (`v0.4.0` et `v0.3.1-arm64`).
- **Fonctionnement dual-cœur : C906 Linux + C906L RTOS.** La mailbox CMDQU est
  vérifiée sur carte en RISC-V (v0.4.0 SD et eMMC : 1000/1000 aller-retours,
  0 erreur, moyenne 48,5 µs SD / 48,8 µs eMMC ; 5000/5000 réponses sous
  charge CPU le 2026-12-28) et en ARM64 (v0.3.1-arm64 : mailbox v2 1000/1000,
  moyenne 13,8 µs, C906L `ok/running=1`). Voir la
  [Matrice de compatibilité matérielle](docs/HARDWARE-MATRIX.md) pour le
  périmètre et les limites.
- **Situation du noyau (important) :** les images RISC-V v0.4.0 démarrent le
  noyau XTheadVector expérimental `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp3` (VLEN 128 ; inclut les modules caméra SG2000 ; Image du noyau
  identique octet pour octet à `1.0.0~exp2` plus les modules caméra ; canal
  expérimental, aucune affirmation générale de vitesse ou de sécurité). Le
  composant APT `experimental` (Pin-Priority -10) contient
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` et `1.0.0~exp3` ainsi que le
  noyau conservateur `7.3.10-corevo` `1.0.0` + `1.0.1` (sans XTheadVector) ;
  le pin APT n'affecte que les installations de paquets APT et ne change pas
  le noyau démarré par une image. Les images v0.3.1-arm64 démarrent Linux
  7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` pour Cortex-A53 (paquet
  correspondant dans `experimental`).
- **TPU :** RISC-V fournit le pilote noyau `cv181x_tpu` (GPL-2.0-or-later,
  DMA-BUF/CMA, `/dev/cvi-tpu0`) avec un unique modèle de test BF16 GEMM ; le
  runtime TPU utilisateur et la pile LLM RISC-V restent des composants de
  carte de test et ne sont pas empaquetés dans APT pour RISC-V. ARM64
  v0.3.1-arm64 embarque `corbian-tpu-runtime` 1.4.0 (GPL-2.0) et
  `corbian-tpu-userspace` 0.1.1 dans APT `main` : runtime-health PASS, INT8
  GEMM PASS, benchmark p50 environ 66 µs, cvimodel 768x1280 BF16 moyenne
  0,867 ms. Aucune affirmation générale de performance ou de model-zoo.
- **Caméra (expérimental, optionnel) :** v0.4.0 RISC-V inclut
  `corbian-camera` 0.1.0 et `corbian-camera-diag` 0.1.0 (APT `experimental`) ;
  l'overlay OV5647 `ov5647-j2.dtbo` est optionnel et n'est pas activé par
  défaut dans `/boot/corbian.env` ; une première image RAW 640x480 a été
  capturée sur matériel. ARM64 v0.3.1-arm64 a vérifié la capture OV5647 MIPI
  RAW 640x480 (overlay non activé par défaut ; modules/outils et patches
  caméra GPL-2.0-only le cas échéant). La qualité d'image, la calibration et
  les tests de stress restent ouverts ; la caméra n'est pas une fonction
  stable.
- **Paquets signés, diagnostic et récupération** - dépôt APT
  multi-architectures signé GPG (`main`, `experimental`), builds reproductibles
  des paquets de base (vérifiés pour keyring, repo, hw-detect),
  `corbian-doctor`, `corbian-update` (vérification de signature, sauvegarde
  avant mise à jour, contrôle de santé, rollback de `/boot`, modules et état
  dpkg), `corbian-stock-rollback`, `corbian-boot-config` (inventaire de
  `/boot`, sauvegarde/vérification et restauration) et `corbian-hw-detect`.
- **Développement Stage 1 (pas une fonction supportée, pas dans les releases
  d'image) :** le projet de pilote 8051 est publié dans l'arbre des sources
  sous `8051/` (module noyau ABI v2 `corbian-8051.ko` GPL-2.0-only en raison
  d'un symbole noyau GPL-only ; firmware heartbeat-v2 270 B, SHA-256
  `9b60a340...` ; outil/firmware/documentation CPUL-1.1 ; tests hôte
  100 PASS / 0 FAIL ; pas d'autoload, lecture seule par défaut
  `allow_write=0`, `owner_confirmed=0`, chemin d'écriture opt-in explicite).
  Les tests carte sur un Milk-V Duo S le 2027-01-02 ont tous deux réussi
  (PASS) : Round 2 sur RISC-V v0.4.0 SD (le preflight accepte le CTRL0 par
  défaut de reset `0x0520000c`, LOAD écrit le profil `0x05200084` masqué sous
  reset maintenu avec relecture SRAM ; `start` avec bootkey a exécuté
  heartbeat-v2 : 122 échantillons cohérents sur 2,5 s, Magic CB51, Version 2,
  Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648, passages de
  retenue de l'octet bas 254->258 et 508->514 ; `stop` a figé 338/676 ;
  20/20 tours répétés PASS) et sur ARM64 v0.3.1-arm64 SD (drapeaux lecture
  seule `0x03cb3ee7` ; LOAD OK, `CTRL0=0x05200084`, relecture SRAM ; `start`
  running avec 229 échantillons cohérents sur 2,5 s, Counter 6->320, Seq
  12->640, passages de retenue de l'octet bas 254->256 et 510->512 ; `stop`
  a figé 325/650 ; 20/20 tours PASS ; `rmmod` propre, dmesg et santé OK).
  Limites restantes : le wrap complet du compteur 32 bits n'est validé qu'en
  simulateur (passages de retenue de l'octet bas observés sur matériel), les
  régressions RTC/alarme, SDIO et mailbox C906L sont ouvertes. Les sources
  sont publiées sur GitHub et le packaging est sous `8051/packaging/` ;
  `corbian-8051` 0.2.1 est installable depuis le dépôt APT multi-arch signé
  (`main`, riscv64 + arm64). Le projet **ne fait partie d'aucun release
  d'image** (pas dans v0.4.0 / v0.3.1-arm64) ; lecture seule par défaut,
  chemin d'écriture opt-in explicite.

## Téléchargement

Tous les releases publiés figurent sur la [page Releases](https://github.com/corcor-org/CorBian/releases).
Les releases actuelles sont **[v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)** (RISC-V, 2027-01-02, build `0.4.0-candidate-20270102`) et **[v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)** (ARM64, 2027-01-02, build `arm64-full` / Run6).

**RISC-V - v0.4.0 (2027-01-02) :**

| Asset | Taille | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-sd.img.xz) | 113 041 328 B | `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-emmc-usb.zip) | 151 601 765 B | `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-build-manifest.json) | 1 880 B | `4dcb8bb07210504222276f86908d9207874897168496b0ac60dd1cfe881736ed` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/SHA256SUMS) | 304 B | `8c68412ac65b06c800ef4a7fe1fcc5f0686ae4577448fb6043f8b9cc654505e8` |

**ARM64 - v0.3.1-arm64 (2027-01-02) :**

| Asset | Taille | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-arm64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-sd.img.xz) | 97 005 748 B | `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d` |
| [`CorBian-DuoS-arm64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-emmc-usb.zip) | 143 150 280 B | `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35` |
| [`CorBian-DuoS-arm64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-build-manifest.json) | 2 498 B | `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/SHA256SUMS) | 736 B | `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b` |

Les sommes de contrôle par release se trouvent toujours dans l'asset
`SHA256SUMS` du tag exact. Téléchargez uniquement depuis le release officiel
et vérifiez les sommes avant d'écrire quoi que ce soit :

- Linux/macOS : `sha256sum -c SHA256SUMS --ignore-missing`
- Windows : `certutil -hashfile <fichier> SHA256` puis comparer avec `SHA256SUMS`.

Le release RISC-V précédent [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
(2027-01-01, build `final-20261231d`) reste disponible comme release
historique ; ses assets figurent dans
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).
`v0.2.0-rc1` est remplacé : son image eMMC contient le FIP eMMC qui ne
démarrait pas le heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
et son image SD est antérieure au changement du FIP SD.

## Installation

**Carte SD (démarrage rapide, RISC-V et ARM64)** - guide complet : [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Téléchargez l'image SD de votre architecture et `SHA256SUMS` depuis le même release et vérifiez la somme :
   - RISC-V : `CorBian-DuoS-riscv64-sd.img.xz` depuis [v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
   - ARM64 : `CorBian-DuoS-arm64-sd.img.xz` depuis [v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
2. Écrivez l'image brute sur la carte microSD entière, pas sur une partition :

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   # ARM64:
   xz -dc CorBian-DuoS-arm64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   Sous Windows, utilisez balenaEtcher ou Raspberry Pi Imager. Remplacez `/dev/sdX` par le périphérique complet de la carte (par exemple `/dev/sdb`, jamais `/dev/sdb1`) ; l'écriture efface la carte.
3. Insérez la carte, branchez l'alimentation USB-C (ou le câble de données USB-C vers l'hôte). La BootROM essaie d'abord la carte SD.
4. Première connexion : `ssh root@192.168.42.1` (gadget USB-C CDC-NCM), la console série sur `ttyS0` (115200 8N1, 3,3 V sur le header J3 - jamais J4), ou `eth0` filaire via DHCP si disponible.
   Les identifiants initiaux sont `root` / `corcor` ; le mot de passe est expiré et **doit être changé à la première connexion**.
5. Après la première connexion, passez SSH en authentification par clé uniquement et désactivez la connexion root par mot de passe sur SSH (voir [docs/INSTALL-SD.md](docs/INSTALL-SD.md), section 6).
6. Vérifiez l'installation : `uname -r` affiche `7.3.10-corevo-xtheadvector-exp` sur les images RISC-V v0.4.0 et `7.3.10-corevo-arm64` sur les images v0.3.1-arm64 ; `corbian-doctor` réussit 17/17 sur la configuration de référence validée. Aucun identifiant Wi-Fi n'est préinstallé ; l'horloge démarre décalée, attendez donc la synchronisation NTP avant `apt-get update`.

**eMMC (USB BootROM / CviBurn)** - guide complet : [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Flashez le paquet eMMC de votre architecture avec l'outil du fournisseur
CviBurn/CviUsbDownload (non fourni par CorBian ; lien dans le guide) :
`CorBian-DuoS-riscv64-emmc-usb.zip` de v0.4.0 ou
`CorBian-DuoS-arm64-emmc-usb.zip` de v0.3.1-arm64. Les deux images eMMC exactes
ont été écrites sur eMMC, relues (SHA-256 identique) et démarrées sur matériel
le 2027-01-02. Le flashage écrase toute l'eMMC.

**Système Debian 13 (Trixie) existant** - guide complet : [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Ajoutez le dépôt APT signé (clé :
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, suite `trixie`,
composant `main`, architecture `riscv64` ou `arm64`) et installez
`corbian-keyring corbian-repo corbian-hw-detect`. Les paquets de noyau sont
optionnels dans le composant APT `experimental` (Pin-Priority -10) ; cette
option APT est indépendante des images d'installation.

**Guide d'installation Windows / Linux / macOS (6 langues, avec prompts IA à copier-coller) :**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**Installation assistée par IA :** les prompts à copier-coller pour
assistants IA se trouvent dans [docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## État de validation

Au 2027-01-02.
Les versions exactes des paquets, les hashes des artefacts et les points
ouverts sont suivis dans [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md),
les détails ARM64 dans [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md)
et la portée fonctionnelle dans [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Périmètre | État |
| --- | --- |
| **Images SD et eMMC RISC-V v0.4.0** (`0.4.0-candidate-20270102`, noyau `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` ; SHA-256 SD `2ee8655f...7d6d`, SHA-256 zip eMMC `cd9243c0...0f2`) | **Validé sur un Milk-V Duo S (2027-01-02) :** images SD et eMMC écrites, relues (SHA-256 identique) et démarrées ; changement forcé du mot de passe root ; `corbian-doctor` 17/17 PASS ; C906L `ok/running=1` ; `corbian-mailbox-ping` 1000/1000 (moyenne 48,5 µs SD / 48,8 µs eMMC) ; WLAN + NTP + `apt-get update` RC=0 ; redémarrage PASS. |
| **Caméra v0.4.0 (expérimental)** | `corbian-camera` 0.1.0 et `corbian-camera-diag` 0.1.0 installés ; overlay `ov5647-j2.dtbo` optionnel (non activé par défaut dans `/boot/corbian.env`) ; première image RAW 640x480 capturée sur matériel. Qualité d'image, calibration et tests de stress ouverts. |
| **Images SD et eMMC v0.3.1-arm64** (build `arm64-full` / Run6, Linux 7.3.10 `7.3.10-corevo-arm64` `1.0.1` ; SHA-256 SD `b9be45df...5c1d`, SHA-256 zip eMMC `c79a16a4...be35`) | **Validé sur un Milk-V Duo S (2027-01-02) :** images SD et eMMC écrites, relues (SHA-256 identique) et démarrées ; changement forcé du mot de passe root ; `corbian-doctor` 17/17 PASS ; 0 unité systemd en échec ; mailbox C906L v2 1000/1000, moyenne 13,8 µs (FIP SD `35c0d978...`, FIP eMMC `ccef9ec9...`) ; OV5647 MIPI RAW 640x480 vérifié (DTB caméra `7843c8ee...` ; overlay non activé par défaut) ; TPU runtime 1.4.0 runtime-health PASS, INT8 GEMM PASS, benchmark p50 environ 66 µs, cvimodel 768x1280 BF16 moyenne 0,867 ms ; AIC8800 `wlan0` + `hci0` UP RUNNING (Wi-Fi non préconfiguré, `corbian-btattach` peut nécessiter une nouvelle tentative au premier démarrage) ; `apt-get update` RC=0 après NTP ; redémarrage PASS. |
| **Images RISC-V v0.3.1** (`final-20261231d`, 2027-01-01) | Release historique, remplacé par v0.4.0 : les images SD et eMMC exactes ont été validées sur un Milk-V Duo S le 2027-01-01 (deux supports démarrés, changement forcé du mot de passe, doctor 17/17 PASS, heartbeat/mailbox-ping C906L, Bluetooth, WLAN/SSH, APT). Voir [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Images v0.3.0** (`final-20261231`) | **Ne pas utiliser - publiées avec un blocage connu :** les deux images verrouillent le compte root (`root:*` dans `etc/shadow`) ; aucune connexion possible. Corrigé dans v0.3.1. Voir [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Images v0.2.0-rc1 / rc2** | Historiques et remplacées ; le FIP eMMC de rc1 ne démarrait pas le heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)). |
| **Canaux de noyau RISC-V** | Canal image (expérimental) : `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (v0.4.0 ; VLEN 128 ; Image identique octet pour octet à `1.0.0~exp2` plus les modules caméra) ; `1.0.0~exp2` et `1.0.0~exp3` dans APT `experimental` (`riscv64`). Paquet conservateur : `7.3.10-corevo` `1.0.0` + `1.0.1` dans APT `experimental` (`riscv64`). Pin-Priority -10 s'applique uniquement aux installations APT. Vérifications carte XTheadVector 24/24 et benchmarks 32/32 (2026-12-27/28, dépendants de la charge ; aucune affirmation générale de vitesse ou de sécurité). |
| **Noyau ARM64** | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53), démarré par v0.3.1-arm64 ; paquet `linux-image`/`dtb` correspondant dans APT `experimental` (`arm64`). |
| **RTOS C906L / mailbox CMDQU** | Vérifié sur carte : RISC-V v0.4.0 1000/1000 aller-retours (moyenne 48,5 µs SD / 48,8 µs eMMC) ; ARM64 v0.3.1-arm64 mailbox v2 1000/1000, moyenne 13,8 µs, `c906l-ctrl status` ok/running=1. |
| **TPU (`cv181x_tpu`) / runtime TPU 1.4.0** | RISC-V : pilote (GPL-2.0-or-later) et un unique modèle de test BF16 GEMM vérifiés ; le runtime TPU utilisateur/la pile LLM est un composant de carte de test, non empaqueté dans APT pour RISC-V. ARM64 : `corbian-tpu-runtime` 1.4.0 (GPL-2.0) et `corbian-tpu-userspace` 0.1.1 dans APT `main` ; runtime-health PASS, INT8 GEMM PASS, benchmark p50 environ 66 µs, cvimodel 768x1280 BF16 moyenne 0,867 ms. |
| **WLAN / Bluetooth (AIC8800)** | RISC-V v0.4.0 : WLAN + NTP + APT vérifiés ; Bluetooth `hci0` est soft-bloqué uniquement au tout premier démarrage - `rfkill unblock bluetooth` le passe en UP RUNNING et cela persiste après redémarrage ; appairage BLE/audio/SPP non testés. ARM64 v0.3.1-arm64 : `wlan0` + `hci0` UP RUNNING ; `corbian-btattach` peut nécessiter une nouvelle tentative au premier démarrage ; Wi-Fi non préconfiguré ; appairage BLE/audio ouverts. |
| **Dépôt APT signé** | Signé GPG, multi-arch (`riscv64` + `arm64`), suite `trixie`, `main` et `experimental` ; le Pin-Priority -10 pour `experimental` s'applique uniquement aux installations APT. |

**Limites connues des releases actuelles :** la chaîne OS indique encore
`0.3.1` sur les deux jeux d'images actuels ; aucune configuration Wi-Fi n'est
préinstallée ; l'horloge démarre décalée, une synchronisation NTP est donc
nécessaire avant `apt-get update` ; l'appairage BLE, l'audio et le SPP
Bluetooth (RISC-V) ainsi que l'appairage BLE/audio (ARM64) ne sont pas testés
ou restent ouverts ; la qualité d'image, la calibration et les tests de stress
de la caméra restent ouverts sur les deux architectures et l'overlay caméra
n'est pas activé par défaut.

**Points ouverts :** fallback au niveau du démarrage après une mise à jour ou
un redémarrage échoué ; revue de sécurité indépendante de l'exception
expérimentale GhostWrite ; archive consolidée des sources GPL/FIP ; revue
juridique des licences ; supports de récupération planifiés ; matrice
d'association Wi-Fi ARM64 et appairage BLE/audio ; qualité/calibration/stress
de la caméra ; points ouverts du pilote 8051 - le wrap complet du compteur
32 bits n'est validé qu'en simulateur, régressions RTC/alarme, SDIO et
mailbox C906L ouvertes (développement Stage 1, pas une fonction supportée et
pas dans les releases d'image).

## Compatibilité matérielle

CorBian cible le **Milk-V Duo S** (Sophgo SG2000, 512 Mo de RAM), qui porte à
la fois un cœur Linux RISC-V T-Head C906 + un cœur RTOS C906L et un ARM64
Cortex-A53. Seul le Duo S est validé sur matériel ; les autres puces/cartes
Sophgo (CV1800B, SG2002, SG2000, CV181x) sont des cibles de portabilité et ne
sont pas encore validées sur matériel. `corbian-hw-detect` et les paquets de
noyau échouent de manière fermée (fail-closed) sur d'autres cartes.

| Composant | RISC-V (`riscv64`, C906 + C906L) | ARM64 (`arm64`, Cortex-A53) |
| --- | --- | --- |
| Plateforme / SoC, base Debian 13 | Vérifié (Milk-V Duo S) | Vérifié (Milk-V Duo S) |
| Cœur CPU | Cœur Linux C906 pris en charge | Cortex-A53 pris en charge (v0.3.1-arm64) |
| RTOS C906L + mailbox CMDQU | Vérifié (v0.4.0 SD et eMMC : `ok/running=1`, 1000/1000 réponses, moyenne 48,5/48,8 µs) | Vérifié (v0.3.1-arm64 : mailbox v2 1000/1000, moyenne 13,8 µs, `ok/running=1` ; FIP SD `35c0d978...`, FIP eMMC `ccef9ec9...`) |
| Noyau | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (expérimental, VLEN 128) ; conservateur `7.3.10-corevo` `1.0.0` + `1.0.1` dans APT `experimental` | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64) ; paquet dans APT `experimental` |
| TPU | Pilote `cv181x_tpu` + unique modèle de test BF16 GEMM vérifiés ; runtime utilisateur/pile LLM non empaqueté dans APT pour RISC-V | `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 dans APT `main` ; runtime-health PASS, INT8 GEMM PASS, benchmark p50 environ 66 µs, cvimodel 768x1280 BF16 moyenne 0,867 ms |
| WLAN / Bluetooth (AIC8800) | WLAN vérifié ; `hci0` soft-bloqué uniquement au tout premier démarrage (`rfkill unblock bluetooth` -> UP RUNNING, persiste) ; appairage BLE/audio/SPP non testés | `wlan0` + `hci0` UP RUNNING ; Wi-Fi non préconfiguré ; `corbian-btattach` peut nécessiter une nouvelle tentative au premier démarrage ; appairage BLE/audio ouverts |
| Carte SD / eMMC | Vérifié (v0.4.0, 2027-01-02 : relecture identique, démarrage, doctor 17/17 PASS) | Vérifié (v0.3.1-arm64, 2027-01-02 : relecture identique, démarrage, doctor 17/17 PASS, 0 unité en échec) |
| Support du noyau XTheadVector | Expérimental ; démarré par les images v0.4.0 (`1.0.0~exp3`) ; paquets APT `1.0.0~exp2` et `1.0.0~exp3` dans `experimental` (optionnels, Pin-Priority -10) ; résultats dépendants de la charge, aucune affirmation générale de vitesse/sécurité | Sans objet |
| Caméra / ISP / VPU | Expérimental : `corbian-camera` 0.1.0 + `corbian-camera-diag` 0.1.0, overlay `ov5647-j2.dtbo` optionnel (non activé par défaut), première image RAW 640x480 capturée ; qualité/calibration/stress ouverts | Expérimental : OV5647 MIPI RAW 640x480 vérifié (DTB caméra `7843c8ee...`) ; modules/outils caméra GPL-2.0-only le cas échéant ; overlay non activé par défaut ; qualité/calibration ouverts |
| Watchdog | Vérifié (réinitialisation observée) ; non intégré à la récupération automatique | Non validé séparément |
| Gadget USB-NCM, console série | Pris en charge (gadget USB-NCM `192.168.42.1/24` ; console série sur `ttyS0`) | Console série prise en charge (bring-up) ; USB-NCM non rapporté séparément |
| Thermique, PMIC, GPIO, I2C, SPI, UART | Partiellement pris en charge | Partiellement pris en charge |
| USB hôte/périphérique | Planifié / partiellement pris en charge | Non validé séparément |
| Audio, Ethernet | Planifié ; disponibilité selon la variante de carte | Non validé séparément |
| Chaîne de démarrage / récupération | Partiellement pris en charge - inventaire `/boot`, sauvegarde/vérification et restauration ; pas de fallback de démarrage automatique | Partiellement pris en charge - mêmes outils ; pas de fallback de démarrage automatique |
| Détection du profil matériel | Pris en charge | Pris en charge |

Voir [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) pour la portée exacte
des tests, les limites de mesure et les liens de preuve ; les détails ARM64
sont dans [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Documentation

Index complet des documents : [docs/README.md](docs/README.md).

| Document | Contenu |
| --- | --- |
| [Vue d'ensemble de l'installation](docs/INSTALLATION.md) | Premier démarrage, voies de connexion, configuration APT, correctif heartbeat C906L via APT |
| Guides d'installation | [Guide d'installation Windows/Linux/macOS, 6 langues + prompts](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [carte SD](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [Debian 13 existant](docs/INSTALL-DEBIAN.md) - [prompts assistants IA](docs/AI-INSTALL-PROMPTS.md) |
| [Structure du dépôt](docs/REPOSITORY-LAYOUT.md) | Branche unique `main` : sources RISC-V à la racine, sources ARM64 sous `arm64/`, nommage des releases/tags, APT multi-arch |
| [État ARM64 2027-01-02](docs/ARM64-STATUS-20270102.md) | Release ARM64 `v0.3.1-arm64`, tests carte SD/eMMC, runtime TPU, caméra et points ouverts |
| [Sources ARM64](arm64/README.md) | Pipeline d'installation ARM64, outils caméra et assets du release |
| [Sources 8051](8051/README.md) | Pilote, firmware, outil, tests, documentation et packaging 8051 Stage 1 (`8051/`) ; tests carte RISC-V et ARM64 PASS, installable depuis APT `main` (`corbian-8051` 0.2.1), pas dans les releases d'image |
| [Matrice de compatibilité matérielle](docs/HARDWARE-MATRIX.md) | Composants vérifiés / pris en charge / expérimentaux / planifiés, limites de mesure |
| [État et manifeste du release](docs/RELEASE-MANIFEST.md) | Versions APT publiées, images construites, preuves de validation, points ouverts |
| [Notes de version 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Release historique `v0.3.1` (2027-01-01), état de validation et postmortem du root verrouillé de v0.3.0 |
| [Notes de version 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Release remplacé `v0.3.0` (2026-12-31) ; blocage connu (root verrouillé) |
| [Notes de version 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Candidats précédents `v0.2.0-rc1` / `v0.2.0-rc2` et les correctifs du 2026-12-29 |
| [Architecture](docs/ARCHITECTURE.md) | Composants système, empaquetage et chaîne de démarrage |
| [Politique de mise à jour](docs/UPDATE-POLICY.md) - [Récupération](docs/RECOVERY.md) | Mises à jour, rollback, restauration stock et récupération |
| [Sécurité](docs/SECURITY.md) | Signature du dépôt, politique de connexion, exception GhostWrite, signalements |
| [Inventaire caméra / ISP / VPU](docs/CAMERA-ISP-VPU.md) - [Bluetooth AIC8800](docs/AIC8800-BLUETOOTH.md) | Inventaire/plan caméra et état expérimental ; état Bluetooth AIC8800 et points ouverts |
| [Feuille de route](docs/ROADMAP.md) | Travaux planifiés |
| [Licences](docs/LICENSES.md) - [Sources GPL et tierces](docs/GPL-SOURCES.md) - [Branding](assets/branding/README.md) | Licences, offre de sources et conditions du logo |

## Actualités

Les actualités et annonces de releases CorBian sont publiées sur le site web
CorBian (un projet de [CorCor.org](https://corcor.org/)) :

- [Index des actualités](https://corbian.corcor.org/fr/news/) - aussi en [English](https://corbian.corcor.org/news/), [Deutsch](https://corbian.corcor.org/de/news/), [Chinese](https://corbian.corcor.org/zh/news/), [Spanish](https://corbian.corcor.org/es/news/), [Russian](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 publié - images SD et eMMC vérifiées avec Bluetooth, correctifs C906L et nouveaux outils de diagnostic (2027-01-01, historique) :**
  [English](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinese](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [French](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanish](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russian](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [Images CorBian 0.3.1 pour carte SD et eMMC : installer Debian 13 sur le Milk-V Duo S (guide d'installation)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Intégration continue

Le workflow [`repository-checks`](.github/workflows/repo-check.yml) s'exécute
à chaque push et pull request sur `main` : contrôles du dépôt et des licences,
suites de tests shell obligatoires et vérification reproductible des paquets
de base. Le badge ci-dessus montre le dernier résultat sur `main`. `main` est
l'unique branche du dépôt.

## Licences

Les composants originaux CorBian couverts par la CorBian Personal Use License
1.1 (CPUL-1.1) sont disponibles sous un modèle de double licence. CPUL-1.1
est source-available et non open source OSI : elle garde CorBian ouvert aux
particuliers, à la recherche et au développement de prototypes tout en
protégeant la valeur de la technologie développée en interne pour la
production et l'usage commercial.

- **Personal Edition :** gratuite pour l'usage privé non commercial par des
  particuliers.
- **Research and Prototype Use :** gratuite et accordée automatiquement (sans
  approbation préalable) aux personnes physiques et organisations (y compris
  universités, instituts de recherche, écoles et entreprises) pour la
  recherche non commerciale, l'enseignement, les travaux d'étudiants,
  l'évaluation et le développement de prototypes et de preuves de concept.
- **Professional Edition :** licence écrite séparée, due lorsque des
  appareils, images ou produits contenant des composants CorBian sont vendus,
  loués ou livrés à des tiers, lorsque le Logiciel ou un prototype est
  exploité en production, ou pour tout autre usage de production ou
  commercial.

Les forks, patches et builds de test non commerciaux créés sous Personal Use
ou Research and Prototype Use peuvent être publiés (p. ex. sur GitHub ou pour
un mémoire) avec un crédit clair à CorBian, cette licence incluse et les
modifications signalées. La revente commerciale, la redistribution ou la
republication en dehors de Personal Use ou Research and Prototype Use
nécessite une autorisation écrite préalable.

Le module noyau mailbox CorBian (`kernel/mailbox/`) ainsi que les patches et
la configuration du noyau sont sous GPL-2.0-only pour la compatibilité avec le
noyau Linux. Le pilote TPU (`cv181x_tpu`) est GPL-2.0-or-later. Le runtime TPU
1.4.0 (`corbian-tpu-runtime`, dérivé des sources Sophgo/Cvitek) est GPL-2.0
selon la décision du propriétaire du projet ; les modules, outils et patches
caméra ARM64 sont GPL-2.0-only le cas échéant. Le firmware AIC8800 est
distribué selon les conditions du fournisseur, telles que documentées dans son
paquet. Les paquets Debian conservent leurs propres licences ; Debian, Linux,
U-Boot, OpenSBI et les autres composants tiers conservent leurs licences
d'origine. Les noms et logos CorBian sont des actifs de marque non couverts
par CPUL-1.1. Voir [LICENSE](LICENSE), [NOTICE](NOTICE),
[docs/LICENSES.md](docs/LICENSES.md), [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md)
et [assets/branding/README.md](assets/branding/README.md).

## FAQ

**Qu'est-ce que CorBian ?**
CorBian est une distribution Linux Debian 13 (Trixie) pour le Milk-V Duo S
(Sophgo SG2000). Elle prend en charge RISC-V 64 bits (T-Head C906 + C906L) et
ARM64 (Cortex-A53). Elle associe l'espace utilisateur Debian 13 standard
(`riscv64` ou `arm64`) à des paquets de noyau et d'arbre de périphériques
spécifiques au Duo S, un initramfs minimal, une configuration de démarrage,
des paquets matériels, des outils de mise à jour et de récupération, des
images d'installation SD et eMMC validées, et un dépôt APT multi-architectures
signé GPG. CorBian fait partie de [CorCor.org](https://corcor.org/).

**Où se trouve le release actuel ?**
Deux releases actuelles ont été publiées le 2027-01-02 :
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) pour
RISC-V (build `0.4.0-candidate-20270102`) et
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
pour ARM64 (build `arm64-full` / Run6). Le release RISC-V précédent `v0.3.1`
(2027-01-01, build `final-20261231d`) reste disponible comme release
historique. Les images v0.3.0 ne doivent pas être utilisées (compte root
verrouillé).

**Quel matériel CorBian prend-il en charge ?**
CorBian est testé et validé sur matériel uniquement sur le Milk-V Duo S
(Sophgo SG2000, 512 Mo de RAM) avec son RISC-V T-Head C906 + C906L et son
ARM64 Cortex-A53. Les autres membres de la famille Sophgo (CV1800B, SG2002,
SG2000, CV181x ; p. ex. Milk-V Duo 64M, Duo 256M) sont des cibles de
portabilité et ne sont pas validés sur matériel. Voir la
[Matrice matérielle](docs/HARDWARE-MATRIX.md) et
[l'État de validation](#état-de-validation).

**CorBian prend-il en charge ARM64 ?**
Oui. Le support ARM64 (Cortex-A53) est intégré dans l'unique branche `main`
sous `arm64/` (`arm64/install/`, `arm64/camera/`) et a été publié le
2027-01-02 comme release `v0.3.1-arm64` (image SD, paquet USB eMMC, manifeste
de build, `SHA256SUMS`) avec Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1`.
Les images SD et eMMC ont été validées sur un Milk-V Duo S le 2027-01-02 ;
voir [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

**Comment installer CorBian sur le Milk-V Duo S (carte SD ou eMMC) ?**
RISC-V : téléchargez `CorBian-DuoS-riscv64-sd.img.xz` et `SHA256SUMS` depuis
le [release v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
ou `CorBian-DuoS-riscv64-emmc-usb.zip` pour l'eMMC. ARM64 : téléchargez
`CorBian-DuoS-arm64-sd.img.xz` ou `CorBian-DuoS-arm64-emmc-usb.zip` depuis le
[release v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64).
Vérifiez la somme, écrivez l'image brute sur la carte microSD entière (par
exemple avec `xz -dc` + `dd` sous Linux/macOS, balenaEtcher ou Raspberry Pi
Imager sous Windows), insérez la carte et branchez l'alimentation USB-C ; les
images eMMC se flashent avec la procédure officielle Milk-V
CviBurn/CviUsbDownload. La première connexion est `root` / `corcor` ; le mot
de passe est expiré et doit être changé à la première connexion. Voir le
[guide SD](docs/INSTALL-SD.md), le [guide eMMC](docs/INSTALL-EMMC.md), le
[guide d'installation pour Windows/Linux/macOS en 6 langues](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
et les [prompts IA à copier-coller](docs/AI-INSTALL-PROMPTS.md). Les systèmes
Debian 13 existants peuvent plutôt ajouter le dépôt APT multi-arch signé
([guide Debian](docs/INSTALL-DEBIAN.md)).

**Quelle est la différence entre CorBian et Armbian ?**
CorBian est une distribution Debian 13 (Trixie) indépendante pour le Milk-V
Duo S et n'est pas un remix Armbian : elle n'utilise aucun dépôt de paquets,
couche d'exécution ou flux de paquets Armbian, construit son espace utilisateur
à partir d'instantanés officiels Debian épinglés, et embarque ses propres
paquets de noyau et d'arbre de périphériques, images SD/eMMC complètes, dépôt
APT signé et outils de mise à jour/récupération. Le travail noyau part de
Linux 7.3.10 plus le jeu de patches Sophgo/Armbian, qui reste GPL-2.0 et est
crédité dans [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md). Armbian est une
distribution communautaire distincte avec ses propres images, paquets et
canaux de support.

**Quel noyau les images actuelles démarrent-elles ?**
Les images RISC-V v0.4.0 démarrent le noyau XTheadVector expérimental
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, inclut les modules
caméra SG2000 ; l'Image du noyau est identique octet pour octet à `1.0.0~exp2`
plus les modules caméra). XTheadVector est expérimental : les vérifications
carte (24/24) et les benchmarks (32/32) ont réussi le 2026-12-27/28, les
résultats dépendent de la charge, et aucune accélération générale ni
assurance de sécurité n'est affirmée ; une revue indépendante de l'exception
expérimentale GhostWrite est ouverte. Le dépôt APT conserve
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3` et le
conservateur `7.3.10-corevo` `1.0.0` + `1.0.1` dans le composant
`experimental` avec Pin-Priority -10, si bien qu'APT ne les installe ou ne
les met à jour que par version exacte ; ce pin APT est indépendant du noyau
déjà démarré par une image. Les images ARM64 v0.3.1-arm64 démarrent Linux
7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` pour Cortex-A53 (paquet
correspondant dans `experimental`). Voir
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**Quelle version de Debian CorBian utilise-t-il ?**
CorBian est basé sur Debian 13 (Trixie), construit à partir d'instantanés
officiels Debian épinglés, pour `riscv64` et `arm64`.

**Que contient le dépôt APT ?**
Le dépôt signé GPG sur https://corbian.corcor.org/apt/ est multi-arch
(`riscv64` + `arm64`), suite `trixie`, composants `main` et `experimental`
(Pin-Priority -10 s'applique uniquement aux installations APT). `main`
contient actuellement `corbian-repo` 0.1.10, `corbian-platform` 0.1.16
(`riscv64`/`all`) / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2,
`corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 +
`corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2,
`corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0,
`corbian-hw-detect` 0.1.1 et `corbian-8051` 0.2.1 (`riscv64`/`arm64`, paquet
Stage 1 séparé). Le composant `experimental` contient
`corbian-camera` 0.1.0, `corbian-camera-diag` 0.1.0, les paquets de noyau
RISC-V (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3`,
`7.3.10-corevo` `1.0.0` + `1.0.1`), `corbian-c906l` 0.1.4 (`arm64`) et
`7.3.10-corevo-arm64` `1.0.1` (`arm64`). Empreinte du keyring :
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`.

**CorBian est-il open source ?**
Les œuvres originales CorBian utilisent CPUL-1.1, une licence source-available
(pas une licence open source OSI). Les patches/configuration du noyau Linux
et le module mailbox sont GPL-2.0-only, le pilote TPU est GPL-2.0-or-later, le
runtime TPU 1.4.0 est GPL-2.0, les modules/outils caméra ARM64 sont
GPL-2.0-only le cas échéant, le firmware AIC8800 est soumis aux conditions du
fournisseur, et Debian, Linux, U-Boot, OpenSBI et les autres composants tiers
conservent leurs licences d'origine. Voir [docs/LICENSES.md](docs/LICENSES.md).

**Quel est l'état du Bluetooth ?**
RISC-V v0.4.0 : le contrôleur AIC8800 `hci0` est soft-bloqué uniquement au
tout premier démarrage ; après `rfkill unblock bluetooth`, il est UP RUNNING
et cela persiste après redémarrage. Appairage BLE, audio et SPP ne sont pas
testés. ARM64 v0.3.1-arm64 : `wlan0` et `hci0` sont UP RUNNING (Wi-Fi non
préconfiguré) ; `corbian-btattach` peut nécessiter une nouvelle tentative au
premier démarrage ; appairage BLE et audio restent ouverts. Voir
[docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**CorBian prend-il en charge la caméra, l'ISP ou le VPU ?**
Le support caméra est expérimental et optionnel, pas une fonction stable. Les
images RISC-V v0.4.0 installent `corbian-camera` 0.1.0 et `corbian-camera-diag`
0.1.0 (APT `experimental`) ; l'overlay `ov5647-j2.dtbo` n'est pas activé par
défaut dans `/boot/corbian.env` et une première image RAW 640x480 a été
capturée. ARM64 v0.3.1-arm64 a vérifié la capture OV5647 MIPI RAW 640x480
(DTB caméra `7843c8ee...` ; overlay non activé par défaut). La qualité d'image,
la calibration et les tests de stress restent ouverts sur les deux
architectures. Aucun support ISP/VPU au-delà de ce bring-up n'est affirmé ;
[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) reste un inventaire et un
plan.

**Quel est l'état de validation matérielle des releases actuelles ?**
Les deux releases actuelles ont été validées sur un Milk-V Duo S le
2027-01-02 : v0.4.0 (RISC-V) images SD et eMMC relues (SHA-256 identique) et
démarrées, changement forcé du mot de passe, doctor 17/17 PASS, C906L
`ok/running=1`, mailbox-ping 1000/1000 (moyenne 48,5 µs SD / 48,8 µs eMMC),
WLAN + NTP + `apt-get update` RC=0, redémarrage PASS ; v0.3.1-arm64 images SD
et eMMC relues et démarrées, changement forcé du mot de passe, doctor 17/17
PASS, 0 unité systemd en échec, mailbox C906L v2 1000/1000 (moyenne 13,8 µs),
OV5647 RAW 640x480 vérifié, TPU runtime 1.4.0 runtime-health/INT8 GEMM PASS,
AIC8800 `wlan0` + `hci0` UP RUNNING, `apt-get update` RC=0 après NTP,
redémarrage PASS. Les images RISC-V v0.3.1 précédentes ont été validées le
2027-01-01. L'état n'est mis à jour qu'à partir de véritables preuves sur
carte - les résultats hôte ou émulés ne comptent jamais comme validation
matérielle.

**Qu'en est-il du pilote 8051 ?**
Oui, le projet de pilote 8051 est publié dans ce dépôt sous `8051/` (module
noyau ABI v2 `corbian-8051.ko` GPL-2.0-only en raison d'un symbole noyau
GPL-only ; firmware heartbeat-v2 270 B, SHA-256
`9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83` ; outil,
firmware et documentation CPUL-1.1 ; tests hôte 100 PASS / 0 FAIL ; pas
d'autoload, lecture seule par défaut avec `allow_write=0` et
`owner_confirmed=0`, chemin d'écriture opt-in explicite). Les deux tests
carte sur un Milk-V Duo S ont été terminés le 2027-01-02 avec PASS :
- RISC-V Round 2 (v0.4.0 SD) : les correctifs de preflight acceptent le CTRL0
  par défaut de reset `0x0520000c` comme chargeable et écrivent le profil
  final `0x05200084` masqué sous reset maintenu ; avec
  `allow_write=1`/`owner_confirmed=1` le module a chargé heartbeat-v2 (état
  loaded, relecture SRAM OK), `start` avec bootkey a exécuté le firmware
  (état running ; 122 échantillons cohérents sur 2,5 s : Magic CB51,
  Version 2, Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648 ;
  passages de retenue de l'octet bas 254->258 et 508->514 observés) et `stop`
  a figé counter/seq à 338/676 et maintenu le reset ; 20/20 tours start/stop
  répétés PASS, `rmmod` propre, aucun Call Trace/WARNING/BUG/Oops/panic.
- ARM64 (v0.3.1-arm64 SD) : drapeaux lecture seule `0x03cb3ee7` ; LOAD OK
  (`CTRL0=0x05200084`, relecture SRAM OK) ; `start` running (229
  échantillons cohérents sur 2,5 s : Counter 6->320, Seq 12->640 ; passages
  de retenue de l'octet bas 254->256 et 510->512 observés) et `stop` a figé
  counter/seq à 325/650 et maintenu le reset ; 20/20 tours répétés PASS,
  `rmmod` propre, dmesg et santé OK.
Limites restantes : le wrap complet du compteur 32 bits n'est validé qu'en
simulateur (passages de retenue de l'octet bas observés sur matériel), les
régressions RTC/alarme, SDIO et mailbox C906L sont ouvertes. Le pilote ne
fait partie d'aucun release d'image (pas dans v0.4.0 ni v0.3.1-arm64) ; les
sources sont publiées sur GitHub et le packaging est sous `8051/packaging/`.
`corbian-8051` 0.2.1 est installable depuis le dépôt APT multi-arch signé
(`main`, riscv64 + arm64) ; lecture seule par défaut, chemin d'écriture
opt-in explicite. Il reste un composant de développement Stage 1 et non une
fonction supportée.

**Puis-je utiliser CorBian gratuitement pour la recherche, l'enseignement ou des prototypes ?**
Oui. CPUL-1.1 inclut le Research and Prototype Use gratuit, accordé
automatiquement par le texte de la licence - aucune approbation préalable,
inscription ou accord écrit n'est nécessaire. Il couvre les personnes
physiques et les organisations (y compris universités, instituts de
recherche, écoles, associations et entreprises) pour la recherche non
commerciale, l'enseignement, les travaux d'étudiants et mémoires,
l'évaluation, les tests, les études de faisabilité, et le développement, la
modification et le test de prototypes et preuves de concept (y compris le
prototypage interne en entreprise).

**Quand ai-je besoin de la Professional Edition ?**
Une licence écrite payante séparée est requise dès qu'un appareil, une image
ou un produit contenant des composants CorBian est vendu, loué ou livré
d'une autre manière à des tiers, lorsque le Logiciel ou un prototype est
exploité en production (par exemple comme serveur, passerelle ou service
client), ou pour tout autre usage de production ou commercial - voir
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**Puis-je publier mon fork, mes patches ou une image de test ?**
Oui - les forks, patches, versions modifiées et builds expérimentaux ou de
test (y compris les images de test reproductibles) non commerciaux créés sous
Personal Use ou Research and Prototype Use peuvent être publiés (p. ex. dans
un dépôt public ou pour un mémoire) à condition que CorBian et le CorBian
Project soient clairement crédités, que la licence CPUL-1.1 soit incluse, que
les fichiers modifiés restent sous CPUL-1.1 et que la publication reste dans
le cadre de Personal Use ou Research and Prototype Use. La revente
commerciale, la redistribution ou la republication en dehors de ces usages
gratuits nécessite une autorisation écrite préalable.

## Contact

Signalements de sécurité et demandes de sources GPL : `apt@corcor.org`

**Langues :** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
