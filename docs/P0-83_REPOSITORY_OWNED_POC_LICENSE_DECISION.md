# P0.83: Repository-Owned PoC License Decision Gate

**Status:** Blocked on an explicit project-owner decision. No license has been selected, and no license text or Cargo metadata has been invented or changed.

**Source:** P0.82 exact-head Dependency License Inventory artifact [17068541970](https://github.com/armanpreet-singh/meowCord/actions/runs/49948661960/artifacts/17068541970), independently checked against GitHub's SHA-256 digest and ZIP integrity. The generated queue contains 839 records.

## 1. Why this is the next priority

The regenerated package-review queue contains two P0 records in category `WORKSPACE_LICENSE_DECISION`. These are meowCord-owned workspace packages rather than third-party dependencies. Both records have an empty Cargo license expression, validation status `NO_LICENSE_DECLARATION`, no declared license file, no license file found, zero package-local license/notice candidates, and state `OPEN`.

| Project | Workspace package | Version | License metadata | Native signal |
|---|---|---:|---|---|
| `livekit-windows` | `meowcord-livekit-windows-poc` | `0.1.0` | No declaration; no license file | No |
| `slint-tokio` | `meowcord-slint-tokio-poc` | `0.1.0` | No declaration; no license file | `custom-build` |

The matching manifests are:

- `poc/livekit-windows/Cargo.toml`
- `poc/slint-tokio-windows/Cargo.toml`

Both declare `publish = false`, but neither declares `license` or `license-file`. The Slint PoC also declares `build = "build.rs"`, which explains its separate custom-build signal. That signal requires its own native-build and third-party notice analysis; it does not determine the project's license.

The current repository tree has no root `Cargo.toml` and no root `LICENSE`, `LICENSE.txt`, `LICENSE.md`, `COPYING` or `NOTICE` file. There is consequently no repository-level license grant to inherit or cite.

## 2. Decision that must not be automated

The project owner must select the intended rights and distribution model before any license declaration is added. The decision may be a proprietary/all-rights-reserved model, a recognized open-source license, a dual-license model, or another explicit arrangement. Examples such as MIT and Apache-2.0 are alternatives to evaluate, not a recommendation or an assumed choice.

Do not add `license = "MIT"`, `license-file`, an MIT/Apache license text, or a permissive copyright grant merely to make Cargo metadata validation green. `publish = false` prevents registry publication of these packages; it does not itself establish the rights for source or binary distribution of the application.

## 3. Required work after the owner decision

1. Record the chosen project and PoC licensing model, the copyright holder(s), and the intended source/binary distribution scope.
2. Add the authoritative repository-level license or proprietary notice text appropriate to that decision.
3. Update both PoC package manifests consistently with the chosen SPDX expression or license-file metadata. Ensure any required license/notice text is actually included in the relevant package evidence scope, rather than relying on an unbundled repository-root file.
4. Regenerate Cargo metadata and the dependency license inventory. Confirm both P0 records reflect the decision and contain the required evidence paths and hashes.
5. Keep native build/link and transitive third-party notice reviews separate. The Slint custom-build signal is not a license conclusion.
6. Re-run the Windows inventory and LiveKit workflow checks. Do not close either P0 row until the evidence and owner decision are recorded and verified.

## 4. Current disposition

Both workspace records remain `P0 / WORKSPACE_LICENSE_DECISION / OPEN`. The full 839-row queue remains OPEN. No project license, contributor rights, third-party compatibility, or redistribution approval is inferred by this audit.

P0.83 is blocked only on the project-owner licensing decision. The evidence and exact file targets are now identified, so implementation can resume immediately after that decision is recorded.
