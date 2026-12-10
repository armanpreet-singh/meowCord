# P0.65 objc2-core-location 0.3.2 archive and workspace-license evidence

**Status:** Implementation is in progress on `audit/p0-65-objc2-core-location-0-3-2-evidence`. Windows CI and archive-derived evidence verification have not yet run.

## Selected dependency identity

P0.65 selects the single `livekit-windows` P0.17 standard-SPDX row for `objc2-core-location 0.3.2`. The distinct `slint-tokio / objc2-core-location 0.2.2` identity was previously captured by P0.48 and is deliberately excluded.

| Project | Lockfile | Version | Cargo.lock SHA-256 |
|---|---|---:|---|
| `livekit-windows` | `poc/livekit-windows/Cargo.lock` | 0.3.2 | `ca347214e24bc973fc025fd0d36ebb179ff30536ed1f80252706db19ee452009` |

The selected row declares `Zlib OR Apache-2.0 OR MIT` through upstream workspace inheritance. P0.17 records no native-build signal for this row. The separate Slint 0.2.2 row is not a second 0.3.2 lockfile record.

## Pinned upstream and license scope

- Upstream repository: `madsmtm/objc2`.
- Immutable upstream commit: `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b` (the `frameworks-0.3.2` release source).
- Package path: `framework-crates/objc2-core-location`.
- Package manifest Git blob: `62ab78962816aeeeee8d8729846516c3330858f7`.
- Root workspace manifest Git blob: `2ebd2c878fc38565ec58ee7593352319344d3c37`.
- Root `LICENSE.md` Git blob: `540ae4c81adb5f64a9f61e222b688880da24300e`.
- The package manifest declares `version.workspace = true`, `repository.workspace = true`, and `license.workspace = true`.
- The root workspace defaults are version `0.3.2`, repository `https://github.com/madsmtm/objc2`, and SPDX `Zlib OR Apache-2.0 OR MIT`.
- The root workspace also sets `license-file = "LICENSE.md"`, but the package does not inherit `license-file`.
- Root `LICENSE.md` places this framework crate in the all-other-crates trio-license group and preserves the Apple SDK/Xcode-derived-works caveat.

These are provenance facts, not a license compatibility decision, legal clearance, or redistribution approval. The upstream annotated release tag is not treated as a cryptographic signature; the source exporter pins the resolved commit and verifies the exact Git blob identifiers.

## Implementation

Four package-specific PowerShell scripts and six Dependency License Inventory workflow stages are being added:

1. Capture the exact registry archive and reconcile only the LiveKit lockfile row.
2. Exercise archive exporter positive and negative fixtures.
3. Verify archive checksum, VCS identity, manifest metadata and the one-row project crosswalk.
4. Capture package, workspace and root license files from the archive-derived immutable commit.
5. Exercise workspace/source provenance positive and negative fixtures.
6. Verify all three pinned Git blob IDs, source hashes, byte sizes, workspace inheritance and Core Location-specific license classification.

The workflow also parses all four new PowerShell scripts before running the stages. No Cargo manifest, Cargo.lock, package version, runtime code or dependency selection is changed by this audit task.

## Verification state

- P0.65 scripts and workflow wiring are committed to the feature branch.
- Exact-head Windows CI: pending.
- Archive-derived source artifact: pending.
- Independent artifact ZIP and file-manifest audit: pending.
- P0.17 target disposition: keep `P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN`.
- All 839 generated package-review rows remain OPEN.

## Exact next action

Run the branch's Dependency License Inventory workflow. Fix any syntax, fixture, archive or source-provenance failures. Independently inspect the resulting artifact before preparing a pull request. Do not merge without explicit repository-owner authorization.
