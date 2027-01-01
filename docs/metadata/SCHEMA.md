# CorBian Status-Metadaten - Schema v1.0

Diese Spezifikation beschreibt die drei zentralen, maschinenlesbaren Dokumente:

- `release.json` - kanonischer, veroeffentlichter Release-Stand, Artefakte, Firmware und APT-Snapshot
- `version.json` - kompakte Versions- und Kanaluebersicht fuer Clients und Generator-Skripte
- `hardware-status.json` - ehrlicher Validierungsstatus je Build, Medium, FIP und Komponente

Die Dokumente sind **abgeleitete, kanonische Metadaten**. Sie ersetzen keine rechtsverbindlichen Release Notes, aber jede Website-, README-, llms- oder JSON-LD-Angabe zu Versionen und Validierung MUSS aus ihnen abgeleitet werden.

## 1. Gemeinsame Konventionen

| Feld | Typ | Regel |
| --- | --- | --- |
| `schema_version` | string | Aktuell `"1.0"`. Erhoehen bei breaking changes. |
| `document` | string | Eines von `release`, `version`, `hardware-status`. |
| `as_of` | string (RFC 3339 UTC) | Zeitpunkt, fuer den der Dokumentinhalt gilt (Beobachtungs-/Snapshottime). |
| Hashes | string | SHA-256 als 64 Kleinbuchstaben-Hexzeichen. |
| Groessen | integer | Bytes. |
| Datum ohne Uhrzeit | string | `YYYY-MM-DD` (UTC-Tag). |
| Nicht vorhanden | `null` | Bewusst kein Wert; z. B. kein stabiler Release vorhanden. |
| Quellen | array<object> | Mindestens `id`; zusaetzlich `url` oder `path`, optional `observed_at`, `sha256`, `note`. |

Zeitangaben sind UTC. Ein `observed_at` in Quellen darf vom `as_of` des Dokuments abweichen, wenn eine Quelle zu einem anderen Zeitpunkt abgefragt wurde; der Unterschied muss dann dokumentiert sein.

## 2. Status-Enums

### 2.1 Validierungsstatus (`hardware-status.json`)

| Wert | Bedeutung |
| --- | --- |
| `validated` | Auf physischer Milk-V Duo S Hardware fuer das genannte Artefakt/den genannten Pfad bestanden; Evidenz vorhanden. |
| `partial` | Ein Teil der erforderlichen Hardware-Pfade ist bestanden, ein anderer Pfad wurde fuer genau dieses Artefakt nicht ausgefuehrt. |
| `pending_hardware_revalidation` | Artefakt ist ausgeliefert oder gestaged, aber fuer genau dieses Artefakt noch nicht auf Hardware validiert. Darf nicht als "validated" bezeichnet werden. |
| `failed` | Auf Hardware beobachteter Fehler fuer dieses Artefakt/diesen Pfad. |
| `not_run` | Kein Hardware-Lauf fuer dieses Artefakt dokumentiert. |
| `not_published` | Noch kein oeffentliches Artefakt vorhanden. |
| `not_available` | Funktion ist im aktuellen Softwarestand nicht verfuegbar. |

### 2.2 Lifecycle eines Builds (`builds[].lifecycle`)

| Wert | Bedeutung |
| --- | --- |
| `current_public_prerelease` | Aktuell oeffentlich publizierter Pre-Release (GitHub + zugehoeriger APT-Stand). |
| `current_public_stable` | Aktuell oeffentlich publizierter stabiler Release (GitHub + zugehoeriger APT-Stand). |
| `superseded` | Durch neueren Build abgeloest; nicht mehr verwenden. |
| `staged_local_not_published` | Nur lokal vorbereitet; nicht gepusht/veroeffentlicht. |

### 2.3 Release-Art (`release_kind` / `canonical.release_kind`)

`stable`, `release-candidate`, `beta`, `alpha` oder `development`. `prerelease` ist das tatsaechliche GitHub-Flag (`true`/`false`), nicht die Erwartung.

## 3. `release.json`

Top-Level-Objekt:

| Feld | Typ | Beschreibung |
| --- | --- | --- |
| `project` | object | `name`, `repository`, `website`, `apt_url`. |
| `current` | object | Kanonischer aktueller oeffentlicher Release (auch wenn es ein Pre-Release ist). |
| `current.tag` | string | Git-Tag, z. B. `v0.2.0-rc2`. |
| `current.project_version` | string | Projektversion ohne Pre-Release-Suffix, z. B. `0.2.0`. |
| `current.release_kind` | string | Siehe 2.3. |
| `current.prerelease`, `current.draft` | boolean | Tatsaechliche GitHub-Flags zum Beobachtungszeitpunkt. |
| `current.published_at` | RFC 3339 | GitHub `published_at`. |
| `current.github_updated_at` | RFC 3339 | GitHub `updated_at` (kann sich durch Metadaten-Edits aendern). |
| `current.html_url` | URL | Direkte Release-URL; nicht `/releases/latest` verwenden. |
| `current.build_label` | string | Build-Label aus Build-Manifest, z. B. `final-20261229c`. |
| `current.build_date` | date | Build-Datum. |
| `current.source_date_epoch` | integer | Reproduzierbarer Build-Zeitstempel. |
| `current.kernel`, `current.kernel_channel`, `current.kernel_package_version` | string | Kernel-Metadaten aus dem Build-Manifest. |
| `current.rootfs_tar_sha256` | hash | Rootfs-Tarball-Hash aus dem Build-Manifest. |
| `current.latest_stable_release` | string\|null | `null`, wenn kein stabiler Release existiert. |
| `current.latest_endpoint` | object | Tatsaechlicher Status des GitHub-Endpunkts `/releases/latest` (`status`, `reason`). |
| `assets` | object | Benannte Assets (`sd_image`, `emmc_usb_image`, `build_manifest`, `sha256sums`). Jedes Asset hat `filename`, `size_bytes`, `sha256`, `download_url`. |
| `assets.*` (Medien) | object | Zusaetzlich `raw_sha256`, `raw_size_bytes`, `root_uuid`, `boot_fat_uuid`, `fip_medium`, `fip_sha256`; eMMC zusaetzlich `cimg_sha256`, `cimg_chunks`, `cimg_label`, `payload_name`, `partition_xml_sha256`. |
| `firmware.emmc_fip`, `firmware.sd_fip` | object | `filename`, `sha256`, `size_bytes`, `included_in_current_image`, `apt_package_versions`, `hardware_validation`, `note`. `hardware_validation` nutzt das Enum aus 2.1. |
| `validation` | object | `overall` (Enum 2.1), `details_ref` auf `hardware-status.json`, `summary` als kurzer, ehrlicher Text. |
| `apt.public` | object | Oeffentlich ausgelieferter APT-Snapshot: `url`, `suite`, `components`, `architectures`, `signing`, `observed_at`, `deployed_at`, `release_file_date`, `experimental_pin_priority`, `packages.main`, `packages.experimental`, `packages_index_sha256`, `packages_index_urls`. |
| `apt.staged_local` | object | Unveroeffentlichter lokaler Staging-Snapshot: `published` (boolean), `observed_at`, `repo_snapshot_mtime`, `repo_path`, `project_version`, `planned_build_label`, `packages` (Name -> Liste aller Versionen), `candidate_versions` (Name -> Kandidat oder `null`), `packages_index_sha256`, `note`. |
| `sources` | array<object> | Quellenobjekte nach Abschnitt 1. |

Regeln:

- `assets.*.sha256` und `assets.*.download_url` muessen zum GitHub-Release `current.tag` gehoeren.
- Die FIP-Hashes in `assets` muessen mit dem Build-Manifest und `firmware` uebereinstimmen.
- `apt.public.packages` darf nur Versionen enthalten, die im oeffentlichen `Packages`-Index tatsaechlich vorkommen.
- `apt.staged_local` darf niemals als oeffentlich ausgeliefert interpretiert werden; `published` ist dann `false`.
- Bei `prerelease: true` und leerem `latest_stable_release` ist `/releases/latest` kein gueltiger Download-Link.

## 4. `version.json`

Kompaktes Dokument fuer Clients, die nur Versionen und Kanalstatus benoetigen.

| Feld | Typ | Beschreibung |
| --- | --- | --- |
| `project` | string | `CorBian`. |
| `canonical` | object | `project_version`, `release_tag`, `release_kind`, `prerelease`, `build_label`, `build_date`, `status` (`published_prerelease`/`published_stable`), `release_url`, `details_ref`, `hardware_status_ref`. |
| `latest_stable` | object\|null | `null`, solange kein stabiler Release existiert. |
| `latest_public` | object | `release_tag`, `prerelease`, `build_label`, `published_at`, `latest_endpoint_http_status`, `note`. |
| `staged_next` | object | `published: false`, `project_version`, `planned_build_label`, `status: "local_staging_not_published"`. |
| `apt` | object | `url`, `suite`, `architectures`, `components`, `experimental_pin_priority`, `public_snapshot` (Zeitpunkte + `versions.main`/`versions.experimental`), `staged_local_candidates` (`published: false`, Kandidaten). |
| `validation` | object | `overall`, `sd_fip`, `emmc_fip`, `summary`. |
| `sources` | array<string> | Kanonische URLs. |

Invarianten gegenueber `release.json`:

- `canonical.release_tag == release.current.tag`
- `canonical.project_version == release.current.project_version`
- `canonical.build_label == release.current.build_label`
- `canonical.prerelease == release.current.prerelease`
- `apt.public_snapshot.versions == release.apt.public.packages`
- `apt.staged_local_candidates.main == release.apt.staged_local.candidate_versions.main`

## 5. `hardware-status.json`

Top-Level-Objekt:

| Feld | Typ | Beschreibung |
| --- | --- | --- |
| `scope` | string | Hardware- und Softwareumfang. |
| `status_definitions` | object | Abbildung der Status-Enums auf Erklaerungen (Enum -> Text). |
| `current_public` | object | `release_tag`, `project_version`, `build_label`, `baseline_build`, `overall_validation`. |
| `open_items` | array<object> | Offene Validierungspunkte mit `id`, `severity`, `summary`, `tracking_issue`, `tracking_issue_state`, `tracking_issue_state_reason`, `closure_note`, `affected_artifacts`, `required_evidence`, `blocked_claim`. |
| `builds` | array<object> | Ein Eintrag je Build-Label, neueste zuletzt. |
| `builds[].build_label` | string | Build-Label. |
| `builds[].release_tag` | string\|null | `null` fuer unveroeffentlichten Staging-Build. |
| `builds[].project_version` | string | Projektversion. |
| `builds[].lifecycle` | string | Enum aus 2.2. |
| `builds[].overall_validation` | string | Enum aus 2.1. |
| `builds[].rootfs_tar_sha256` | hash | Optional; aus Build-Manifest. |
| `builds[].included_package_versions` | object | Paket -> Version in diesem Build (soweit belegt). |
| `builds[].media.sd`, `builds[].media.emmc` | object | `artifact`, `sha256` (sofern publiziert), `fip_sha256`, `fip_medium`, `base_validation`, `c906l_heartbeat_validation`, `effective_status`, `detail`. Bei unveroeffentlichten Builds stattdessen `status: "not_published"`. |
| `builds[].evidence` | array<string> | Pfade/URLs. |
| `builds[].evidence_note` | string | Optional; Einschraenkungen der Evidenz. |
| `components` | object | Komponentenstatus (`soc_platform`, `c906_linux`, `c906l_rtos_and_mailbox_emmc_path`, `c906l_rtos_and_mailbox_sd_path`, `storage_emmc`, `storage_sd`, `xtheadvector`, `tpu`, `wlan_aic8800`, `bluetooth`). Jede Komponente hat `status` (Enum 2.1), `detail` und `evidence`. |
| `sources` | array<object> | Quellenobjekte nach Abschnitt 1. |

Regeln:

- Ein geschlossenes Issue ist **kein** Validierungsnachweis. `tracking_issue_state: "closed"` und `hardware_validation: "pending_hardware_revalidation"` duerfen gleichzeitig stehen, wenn der Close-Kommentar die Validierung ausdruecklich auf spaeter verschiebt.
- `overall_validation` darf nur `validated` sein, wenn alle beworbenen Medien/Pfade fuer genau dieses Build-Label validiert sind.
- `blocked_claim` formuliert die Aussage, die bis zum Vorliegen der `required_evidence` nicht verwendet werden darf.
- Der Status eines FIP gilt hashbezogen. Enthaelt eine neue Paketversion denselben FIP-Hash, erbt sie den Validierungsstatus dieses Hashes (z. B. `corbian-firmware-fip` 0.1.2 enthaelt weiterhin SD-FIP `b8f1c1bf...9941`).

Invarianten gegenueber `release.json`:

- `current_public.release_tag == release.current.tag`
- `current_public.build_label == release.current.build_label`
- `current_public.overall_validation == release.validation.overall`
- `builds[lifecycle=current_public_prerelease].build_label == release.current.build_label`
- `firmware.*.hardware_validation == builds[current].media.*.c906l_heartbeat_validation` (FIP-bezogen)

## 6. Pflege- und Generierungsregeln

1. Release veroeffentlichen -> GitHub-Release, Build-Manifest und `SHA256SUMS` pruefen; danach `release.json` und `version.json` aktualisieren.
2. APT deployen -> signierten `Packages`-Index verifizieren; `apt.public` und `version.json.apt.public_snapshot` gemeinsam aktualisieren.
3. Neuen Build bauen -> `builds[]` in `hardware-status.json` ergaenzen; Status `not_run`, bis Evidenz vorliegt.
4. Hardware-Test -> Evidenz unter `evidence/<datum>/` ablegen und den betroffenen FIP-/Build-Status nur fuer den getesteten Hash/Build auf `validated` setzen.
5. Website, README, llms.txt/llms-full.txt, JSON-LD und `apt-index.html` werden aus diesen Dateien generiert oder dagegen geprueft. Manuelle Versionstexte sind zu vermeiden.
6. `as_of` bei jeder Aktualisierung setzen. Quellen mit abweichendem Beobachtungszeitpunkt separat datieren.
