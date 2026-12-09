# P0.50 objc2-metal 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.50 selects the single `slint-tokio` lockfile entry from the P0.17 Appendix A queue.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-metal` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `dd0cba1276f6023976a406a14ffa85e1fdd19df6b0f737b063b95f6c8c7aadd6` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No |

The separate `slint-tokio / objc2-metal 0.3.2` record has checksum `a0125f776a10d00af4152d74616409f0d4a2053a6f57fa5b7d6aa2854ac04794` and is a different dependency identity. It is explicitly out of scope. The archive fixture includes this second lockfile version and asserts that it is excluded from the 0.2.2 crosswalk. No Cargo manifest, lockfile, dependency, feature, SPDX declaration, or build configuration is changed by P0.50.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-metal`.

Verified Git tree blob identities:
- Package `Cargo.toml`: `ae58d092be07fb06a02d86c040e8d68b77e36947`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The package manifest at this immutable commit identifies `objc2-metal` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` license declaration. The root workspace uses `framework-crates/*` membership and does not provide inherited workspace license metadata.

## 3. Verified archive and source evidence

Independent archive and source capture is complete. Exact-head Windows CI run [48259488217](https://github.com/armanpreet-singh/meowCord/actions/runs/48259488217) passed all 149 steps, including all six P0.50 archive/source capture, fixture, and verification gates.

- Published crate archive: 75,276 bytes; SHA-256 `dd0cba1276f6023976a406a14ffa85e1fdd19df6b0f737b063b95f6c8c7aadd6`, exactly matching the selected `slint-tokio` Cargo.lock record.
- Archive identity: `objc2-metal 0.2.2`, MIT, repository `madsmtm/objc2`, immutable VCS commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-metal`.
- Archive content: 75 regular files, zero non-regular members, and zero package-contained license/notice candidates.
- Archive compact manifest: 8 entries. All file sizes and SHA-256 values independently verified.
- Pinned source compact manifest: 4 entries. All file sizes and SHA-256 values independently verified; all three Git blob identities match the package manifest, workspace root manifest, and root `LICENSE.txt`.
- The archive fixture included the separate `objc2-metal 0.3.2` lock row and passed its explicit exclusion assertion. The final 0.2.2 project/lock crosswalk contains one `slint-tokio` record only.
- The P0.17 Appendix A remains 92 records, all `OPEN`. The artifact package-review queue remains 839/839 `OPEN`; the target is `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`, with zero candidate evidence and no native-build signal.

Artifact [16262663012](https://github.com/armanpreet-singh/meowCord/actions/runs/48259488217/artifacts/16262663012) is 9,134,010 bytes with digest `sha256:272467c302b4d5ffb1ed11ff58f7c162c90c7294df07e56bc254818a4e04d100`. The downloaded ZIP SHA-256 independently matches the published artifact digest.

## 4. Current status

<badge>Done</badge> P0.50 archive/source evidence and exact-head CI artifact verification are complete. The P0.17 package-review record remains OPEN.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not establish complete notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.

## 6. P0.50 capture implementation

Four package-specific PowerShell scripts implement archive capture, pinned source capture, and positive/negative fixtures. The archive fixture also includes the distinct `objc2-metal 0.3.2` Cargo.lock record and confirms that only the 0.2.2 target enters the P0.50 evidence crosswalk. The Windows workflow includes four syntax checks and six archive/source capture, fixture, and verification stages. All six P0.50 stages passed in workflow run [48259488217](https://github.com/armanpreet-singh/meowCord/actions/runs/48259488217). The published artifact and all compact manifests were independently inspected.
