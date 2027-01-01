<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Logo CorBian" width="520">
</p>

> **Note (2027-01-01):** current release is `v0.3.1` (build `final-20261231d`); canonical details are in [README.md](README.md) and [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).

# CorBian

**Libérez le potentiel de votre Milk-V Duo S.**

Debian 13. RISC-V 64 bits. Fonctionnement à double cœur. Accélération matérielle.

CorBian associe l’écosystème Debian 13 (Trixie) à une intégration matérielle
dédiée pour le Milk-V Duo S et son SoC Sophgo SG2000.

- **Espace utilisateur Debian 13 Trixie** — construit à partir des instantanés
  officiels Debian épinglés ; CorBian n’ajoute que les composants spécifiques au
  Duo S : noyau, arbre de périphériques, initramfs, démarrage et récupération
  (aucune application préinstallée ni service constructeur).
- **Double cœur sous Linux 7.3.10** — C906 Linux et C906L RTOS fonctionnent
  simultanément ; la boîte aux lettres CMDQU est vérifiée avec 1000/1000
  échanges (0 erreur) et 5000/5000 réponses sous charge.
- **Accélération matérielle** — intégration noyau du TPU (`cv181x_tpu`,
  DMA-BUF/CMA) et noyau XTheadVector expérimental
  (VLEN 128 ; 24/24 contrôles carte, 32/32 benchmarks ; démarré par l’image
  0.3.1, sans garantie générale de performance ou de sécurité).
- **Paquets signés, diagnostic et récupération** — dépôt APT signé GPG,
  paquets de base reproductibles, `corbian-doctor`, `corbian-update` avec
  sauvegarde avant mise à jour et rollback fichiers/paquets,
  `corbian-stock-rollback` et `corbian-boot-config` pour l’inventaire, la
  sauvegarde/vérification et la restauration de `/boot`.

## Premiers pas

- [Télécharger les images d’installation et les sommes de contrôle (release GitHub)](https://github.com/corcor-org/CorBian/releases)
- [Vue d’ensemble de l’installation](docs/INSTALLATION.md)
- [Guide d’installation pour Windows, Linux et macOS (6 langues)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
- Guides d’installation (en anglais) : [carte SD](docs/INSTALL-SD.md) | [eMMC](docs/INSTALL-EMMC.md) | [depuis Debian 13](docs/INSTALL-DEBIAN.md)
- Invites d’installation pour assistants IA : [carte SD / eMMC / Debian](docs/AI-INSTALL-PROMPTS.md)
- [Support matériel](docs/HARDWARE-MATRIX.md)
- [Notes de version 0.3.1](docs/RELEASE-NOTES-0.3.1.md)
- [État et manifeste de version](docs/RELEASE-MANIFEST.md)
- [Site web](https://corbian.corcor.org/fr/) | [Dépôt APT](https://corbian.corcor.org/apt/)

Installez CorBian sur un Milk-V Duo S à partir de l’image SD ou eMMC validée
([téléchargements et sommes de contrôle](https://github.com/corcor-org/CorBian/releases)),
ou ajoutez CorBian à un système Debian 13 (Trixie) `riscv64` existant.

**Version 0.3.1 (build `final-20261231d`).** Les images SD et eMMC publiées
démarrent le noyau XTheadVector expérimental
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`. Le composant APT `experimental`
(Pin-Priority -10) ne concerne que l’installation et la mise à jour des
paquets APT et reste indépendant du noyau démarré par l’image ; le noyau
conservateur `7.3.10-corevo` `1.0.0` est un paquet APT expérimental séparé
(opt-in par version exacte). Le composant `main` contient les outils de la
plateforme et le firmware. Voir
[État et manifeste de version](docs/RELEASE-MANIFEST.md) pour les versions
publiées.

L’utilisation personnelle non commerciale, la recherche et le développement de
prototypes sont gratuits sous CPUL-1.1 pour les composants couverts (y compris
la recherche universitaire et les prototypes en entreprise, hors production et
usage commercial) ; les composants GPL conservent leurs licences.
Source-available, pas open source OSI.

**Langues :** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)

## Documentation (en anglais)

- [Architecture](docs/ARCHITECTURE.md)
- [Installation](docs/INSTALLATION.md)
- [Support matériel et matrice de compatibilité](docs/HARDWARE-MATRIX.md)
- [État et manifeste de version](docs/RELEASE-MANIFEST.md)
- [Politique de mise à jour](docs/UPDATE-POLICY.md)
- [Récupération](docs/RECOVERY.md)
- [Sécurité](docs/SECURITY.md)
- [Feuille de route](docs/ROADMAP.md)
- [Licences](docs/LICENSES.md) | [Sources GPL et tierces](docs/GPL-SOURCES.md)

## Licences

Les composants originaux CorBian couverts par la licence CorBian Personal Use
License 1.1 (CPUL-1.1) suivent un modèle de double licence. CPUL-1.1 est
source-available et non open source OSI : elle garde CorBian ouvert pour un
usage privé par des particuliers tout en protégeant la valeur de la
technologie auto-développée pour les organisations et l’usage commercial.

- **Édition personnelle :** gratuite pour un usage privé et non commercial par
  des particuliers.
- **Recherche et prototypage :** gratuits pour les particuliers et les
  organisations (y compris universités, instituts de recherche et entreprises)
  pour la recherche non commerciale, l’enseignement, l’évaluation/les tests et
  le développement de prototypes et de concepts (hors production et usage
  commercial).
- **Édition professionnelle :** licence écrite séparée pour l’usage commercial,
  la production et l’usage organisationnel au-delà de la recherche et du
  prototypage.

Le module noyau de boîte aux lettres CorBian (`kernel/mailbox/`), les patches
et la configuration du noyau sont sous GPL-2.0-only pour la compatibilité avec
Linux. Le pilote TPU (`cv181x_tpu`) est sous GPL-2.0-or-later. Debian, Linux,
U-Boot, OpenSBI et les autres composants tiers conservent leurs licences
d’origine. Voir [LICENSE](LICENSE), [NOTICE](NOTICE), [docs/LICENSES.md](docs/LICENSES.md)
et [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md).

## Contact

Rapports de sécurité et demandes de sources GPL : `apt@corcor.org`
