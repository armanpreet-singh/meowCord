# P0.75 libseat 0.2.4 and libseat-sys 0.2.0 archive/source evidence

**Status:** Implementation and archive/source evidence capture are in progress on `audit/p0-75-libseat-pair-evidence-mainline`, based on main commit `4426a949716b9c46d5370c84a4c2483259d9a65d`. Exact crates.io archive checksums, embedded Cargo VCS identities, package-local notice candidates and byte-level source crosswalks must pass Windows CI before any source pin is treated as archive-confirmed.

## Selected P0.17 identities

| Field | `libseat` | `libseat-sys` |
|---|---|---|
| Project | `slint-tokio` | `slint-tokio` |
| Lockfile | `poc/slint-tokio-windows/Cargo.lock` | `poc/slint-tokio-windows/Cargo.lock` |
| Version | `0.2.4` | `0.2.0` |
| Cargo.lock SHA-256 | `6656c69b6e0366ffb83faa232f3e4fda5fc91161722d140f2c95ce2e90b1ef31` | `e8a484fa48be5f62a8d3ffed767779d0ab808cfead91de98ef4362d469097dfb` |
| Cargo SPDX | `MIT` | `MIT` |
| Native build/link signal | YES | YES |
| Upstream repository lead | `PolyMeilex/libseat-rs` | `PolyMeilex/libseat-rs` |
| Package path candidate | repository root | `libseat-sys` subdirectory |
| Package-specific source commit candidate | `00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c` | `cfc67eeb449b5a034a192a2fa8d23ca44d59832d` |

The two archive identities must remain separate even though they share an upstream Git repository. The commit and package-path values above are candidates identified from upstream version-bump history. They are not treated as verified published-crate provenance until the exact crates.io archive's embedded `.cargo_vcs_info.json` matches them.

## Upstream observations

At the candidate source commit for `libseat 0.2.4`, the root package manifest declares version `0.2.4`, MIT and the `PolyMeilex/libseat-rs` repository. Its root `build.rs` uses pkg-config to locate system `libseat`; the default `custom_logger` feature also compiles `log_handler/log_handler.c` with `cc`.

At the candidate source commit for `libseat-sys 0.2.0`, the nested `libseat-sys/Cargo.toml` declares version `0.2.0`, MIT and the same repository. Its build script probes system `libseat` through pkg-config and contains an optional `use_bindgen` generation path. This package is rooted at `libseat-sys/`, not at the repository root.

The candidate root and nested source trees contain no common `LICENSE`, `LICENSE.txt`, `LICENSE-MIT`, `LICENSE-APACHE`, `COPYING`, `NOTICE` or `AUTHORS` filename at the inspected commits. CI will repeat the path probes against the exact immutable commits and will also inventory license/notice candidates inside each published crate. The absence of a file at these probed paths does not determine license validity or compatibility.

## Implementation

The P0.75 workflow adds separate evidence for each archive:
- unique Slint Cargo.lock row and checksum match;
- safe archive path and entry-type validation;
- published Cargo.toml name, version, repository and MIT expression;
- embedded Cargo VCS SHA and optional `path_in_vcs` consistency;
- published build script and native build/link boundary;
- package-local LICENSE/NOTICE candidate inventory;
- complete package-file size/SHA-256 manifest;
- immutable upstream Git blob SHA-1 and source SHA-256 crosswalk;
- root and `libseat-sys/` license/notice path probes at each pinned commit.

The scripts do not change Cargo manifests, Cargo.lock, dependency selection, runtime behavior or distribution configuration.

## Validation status

- Mainline baseline: `4426a949716b9c46d5370c84a4c2483259d9a65d`.
- Dependency License Inventory push run [48949899376](https://github.com/armanpreet-singh/meowCord/actions/runs/48949899376) started on the P0.75 branch. The PowerShell syntax validation and pinned Git helper tests passed; archive/source capture is scheduled later in the workflow.
- Archive checksum and Cargo VCS identity checks: pending Windows workflow.
- Archive-to-source byte comparison and Git blob checks: pending Windows workflow.
- Evidence artifact size/digest and per-file manifest inspection: pending.

## Disposition

Both P0.17 package rows remain `P2 / STANDARD_IDENTITY_MISSING_EVIDENCE / OPEN`. MIT metadata and upstream repository source do not by themselves prove that published package archives contain complete license and notice material. Do not close either review row or infer legal clearance or redistribution approval from evidence capture.

## Next action

Complete the P0.75 exact-head Dependency License Inventory run, inspect its archive/source artifact and correct any archive/source identity mismatch before recording the final report. Preserve separate commit/path provenance for the two crates and keep both P0.17 rows OPEN pending human review.
