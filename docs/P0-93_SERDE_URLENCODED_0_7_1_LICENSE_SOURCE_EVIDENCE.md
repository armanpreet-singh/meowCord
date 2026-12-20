# P0.93: serde_urlencoded 0.7.1 Archive and Pinned-Source Evidence

**Status:** Merged through PR [#116](https://github.com/armanpreet-singh/meowCord/pull/116) as `fabfc83ab81b79e800c5744bccdb9dfb2155df49`. Engineering archive/source evidence and exact-head Windows validation are complete; human license review remains open.
**Target:** `livekit-windows / serde_urlencoded 0.7.1`, P1 / `LEGACY_SEPARATOR_SOURCE_TEXT` / OPEN.
**Cargo.lock and archive SHA-256:** `d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd`.
**Archive size:** 12,822 bytes.
**Upstream repository and pinned commit:** `https://github.com/nox/serde_urlencoded`, commit `d8bc15d16adf6b3ba6ae46d199d7109cf5079efa`, package path empty (repository root).
**Raw Cargo license expression:** `MIT/Apache-2.0`, preserved unchanged as `UNRESOLVED_LEGACY_SLASH`.
**Package-local license candidates:** `LICENSE-APACHE` and `LICENSE-MIT`; both match the refreshed inventory SHA-256 values.
**Native build/link signal:** false.

## Verified archive and source evidence

- The exact published crates.io archive matches the single LiveKit Windows Cargo.lock record.
- Archive member paths, duplicates, member types and reparse-point safety are validated; no links or special members are accepted.
- The archive contains 18 package members. Sixteen non-generated published files match the Cargo-VCS-pinned immutable Git tree by byte size, SHA-256 and Git blob SHA-1. Two generated Cargo metadata records are classified separately.
- The source crosswalk includes the original published manifest and both package-local license files.
- All 24 source evidence manifest entries match their recorded sizes and SHA-256 values.
- The upstream README's Apache-2.0-or-MIT-at-recipient-option wording is captured as source context only.

## Exact PR-head validation

| Workflow | Run | Result |
|---|---|---|
| P0.93 serde_urlencoded archive/source evidence | [50620061496](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496) | Passed, 9/9 |
| Dependency License Inventory | [50620061484](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484) | Passed, 294/294 |
| LiveKit Windows Audio PoC | [50620061494](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061494) | Passed, 31/31 |

PR [#116](https://github.com/armanpreet-singh/meowCord/pull/116) merged on 2026-12-20 as `fabfc83ab81b79e800c5744bccdb9dfb2155df49`.

PR evidence artifact [17363742213](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496/artifacts/17363742213), 71,580 bytes, SHA-256 `95b41e92c431bf2aa5ff77833e3c684fd547d1bd7e6e200abc70108f24d0c797`, was independently downloaded, digest-verified and ZIP-tested. The exact PR-head Dependency License Inventory artifact [17362939723](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484/artifacts/17362939723), 18,444,605 bytes, SHA-256 `da17ad68fa43afe60faa55374f24987530b2940caa54c827f30a0aeb4a5a9580`, was independently downloaded and checked. Its regenerated 839-row queue keeps the serde_urlencoded record P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN with the same raw value, the same two candidate hashes and no native-build signal.

## License and review boundary

Preserve `MIT/Apache-2.0` verbatim. Do not normalize it to SPDX `OR` or `AND`, close the P1 record, infer license compatibility, or claim legal clearance or redistribution approval. The upstream README and two license texts are evidence for human review only.

P0.93 changes no Cargo.toml, Cargo.lock, dependency selection or runtime source. P0.83 remains a separate blocked project-owner licensing decision for the repository-owned Windows PoC workspace packages. Physical P0.2/P0.3 acceptance is not addressed by this evidence task.
