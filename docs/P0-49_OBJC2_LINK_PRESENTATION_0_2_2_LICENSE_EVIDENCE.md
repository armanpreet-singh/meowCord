# P0.49 objc2-link-presentation 0.2.2 Evidence Target

## 1. Exact dependency identity

P0.49 selects the single `slint-tokio` lockfile entry from the P0.17 Appendix A queue.

| Field | Verified value |
|---|---|
| Project | `slint-tokio` |
| Crate | `objc2-link-presentation` |
| Version | `0.2.2` |
| Cargo.lock SHA-256 | `a1a1ae721c5e35be65f01a03b6d2ac13a54cb4fa70d8a5da293d7b0020261398` |
| Cargo SPDX declaration | `MIT` |
| P0.17 native-build signal | No |

This is the `objc2-link-presentation 0.2.2` record from `poc/slint-tokio-windows/Cargo.lock`. Other objc2 packages and version lines are separate dependency identities and are not included. No Cargo manifest, lockfile, dependency, feature, SPDX declaration, or build configuration is changed by P0.49.

## 2. Immutable upstream source pin

The source repository is `madsmtm/objc2`, pinned to commit `e282618be4c3a3b9542957e0c8540e9588472ce8`. The package source path is `framework-crates/objc2-link-presentation`.

Verified Git tree blob identities:
- Package `Cargo.toml`: `69544664383abf2c4d75cb3bdd1f0e58717797e8`
- Workspace root `Cargo.toml`: `101da673b2274b0824e2225bc2333c86a0c7da12`
- Root `LICENSE.txt`: `e9ab3babc0d8602b83dccde8a462f8f3dc1e52ad`

The package manifest at this immutable commit identifies `objc2-link-presentation` version `0.2.2`, repository `https://github.com/madsmtm/objc2`, and a direct `MIT` license declaration. The root workspace uses the `framework-crates/*` member pattern and has no `[workspace.package]` license inheritance block.

## 3. Verified archive and source evidence

The following work must be established from the exact published crate archive and Windows CI, not inferred from the source manifest:

Independent archive and source capture is complete. Exact-head Windows CI run [48254545768](https://github.com/armanpreet-singh/meowCord/actions/runs/48254545768) passed all 143 steps, including all six P0.49 archive/source capture, fixture, and verification gates.

- Published crate archive: 4,440 bytes; SHA-256 `a1a1ae721c5e35be65f01a03b6d2ac13a54cb4fa70d8a5da293d7b0020261398`, exactly matching the selected `slint-tokio` Cargo.lock record.
- Archive identity: `objc2-link-presentation 0.2.2`, MIT, repository `madsmtm/objc2`, immutable VCS commit `e282618be4c3a3b9542957e0c8540e9588472ce8`, path `framework-crates/objc2-link-presentation`.
- Archive content: 12 regular files, zero non-regular members, and zero package-contained license/notice candidates.
- Archive compact manifest: 8 entries. All file sizes and SHA-256 values independently verified.
- Pinned source compact manifest: 4 entries. All file sizes and SHA-256 values independently verified; all three Git blob identities match the package manifest, workspace root manifest, and root `LICENSE.txt`.
- The target's P0.17 record remains `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`, with zero collected candidates and no native-build signal. The 839-row review queue remains 839/839 `OPEN`; 92 rows remain P2.

Artifact [16260731778](https://github.com/armanpreet-singh/meowCord/actions/runs/48254545768/artifacts/16260731778) is 9,043,625 bytes with digest `sha256:a1e4ab2f59046d18b18f65ab13d17d2272dfa3c212c662e179ab35ee950778aa`. The downloaded ZIP's SHA-256 independently matches the published artifact digest.

## 4. Current status

<badge>Done</badge> P0.49 archive/source evidence and exact-head CI artifact verification are complete. The P0.17 package-review record remains OPEN.

## 5. Review boundary

The upstream MIT declaration is source evidence only. It does not establish complete notices, resolve Apple SDK-derived materials, select meowCord's distribution license, or authorize redistribution. Keep the P0.17 target record `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.

## 6. P0.49 capture implementation

Four package-specific PowerShell scripts implement archive capture, source capture, and positive/negative fixtures. The Windows workflow includes four syntax checks and six archive/source capture, fixture, and verification stages. All six P0.49 gates passed in workflow run [48254545768](https://github.com/armanpreet-singh/meowCord/actions/runs/48254545768). The artifact and all compact manifests were independently inspected.
