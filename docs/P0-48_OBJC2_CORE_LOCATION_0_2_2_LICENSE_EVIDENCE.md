# P0.48 objc2-core-location 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.48 selects the single `slint-tokio` lockfile entry from the P0.17 Appendix A queue.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-core-location` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `000cfee34e683244f284252ee206a27953279d370e309649dc3ee317b37e5781` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No |

The similarly named `livekit-windows / objc2-core-location 0.3.2` lock entry has checksum `ca347214e24bc973fc025fd0d36ebb179ff30536ed1f80252706db19ee452009` and is a separate dependency identity. It is explicitly out of scope. No Cargo manifest, lockfile, dependency, feature, SPDX declaration, or build configuration is changed by P0.48.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-core-location`.

Verified Git tree blob identities:
- Package `Cargo.toml`: `353861c70ff6873c94212b9735d28f417f6094ea`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The package manifest at this immutable commit identifies `objc2-core-location` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` license declaration.

## 3. Verified archive and source evidence

The following work is not complete and must not be inferred from the source-tree pin:

The exact published archive, archive-derived VCS provenance, pinned upstream source files, Windows fixtures, and compact evidence manifests were captured and verified on the P0.48 feature branch.

- Crate archive: 13,100 bytes; SHA-256 exactly matches Cargo.lock `000cfee34e683244f284252ee206a27953279d370e309649dc3ee317b37e5781`.
- Archive identity: `objc2-core-location 0.2.2`, repository `madsmtm/objc2`, immutable VCS commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-core-location`.
- Published archive license/notice candidates: 0.
- Archive evidence compact manifest: 8 entries. All 8 file sizes and SHA-256 values independently verified.
- Pinned source evidence compact manifest: 4 entries. All 4 file sizes and SHA-256 values independently verified; the package manifest, workspace manifest, and root `LICENSE.txt` canonical Git blob IDs all match the immutable source pins.
- The original Appendix A remains 92 records; the generated package-review queue remains 839 records, all `OPEN`.

Artifact: [workflow run 48251258391](https://github.com/armanpreet-singh/meowCord/actions/runs/48251258391), artifact ID `16259345823`, size 9,025,619 bytes, SHA-256 `3d1b2a9832c7e777266c5bef0c88b92edf7d472b9fba69ac450aed1958d87b61`. The workflow passed all 135 steps, including all six P0.48 archive/source capture, fixture, and verification stages.

## 4. Current status

<badge>Done</badge> P0.48 evidence capture and CI artifact verification are complete. The P0.17 package-review row remains OPEN.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not establish complete notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.


## 6. P0.48 capture implementation

Four package-specific PowerShell scripts now implement archive capture, source capture, and positive/negative fixtures. The Windows workflow adds four syntax checks and six archive/source capture, fixture and verification stages.

The source exporter and workflow pin the package manifest Git blob `353861c70ff6873c94212b9735d28f417f6094ea`, workspace manifest blob `101da673b2274b0824e2225bc2333c86a0c7da12`, and root MIT license blob `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`.

Exact-head Windows execution and independent artifact inspection passed on workflow run [48251258391](https://github.com/armanpreet-singh/meowCord/actions/runs/48251258391). The archive and source manifests were independently reconciled. The P0.17 target remains OPEN; source MIT evidence does not constitute redistribution approval.
