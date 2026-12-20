# P0.93: serde_urlencoded 0.7.1 Archive and Pinned-Source Evidence

**Status:** Implementation added on branch `audit/p0-93-serde-urlencoded-0-7-1-archive-source-evidence`; exact Windows validation pending.
**Selection:** Mainline Dependency License Inventory artifact [17312715390](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018118/artifacts/17312715390), SHA-256 `b6f03ee924b899a86db86986601c162cae1777c3a83c688681d89e5d554e19a3`, downloaded and independently rehashed. The generated queue contains 839 OPEN rows. The selected record is `livekit-windows / serde_urlencoded 0.7.1`, P1 / `LEGACY_SEPARATOR_SOURCE_TEXT` / OPEN.
**Cargo.lock SHA-256:** `d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd`.
**Upstream repository:** `https://github.com/nox/serde_urlencoded`.
**Raw Cargo license expression:** `MIT/Apache-2.0`.
**Queue candidate files:** `LICENSE-APACHE` and `LICENSE-MIT`; both were captured in the refreshed inventory.
**Native build/link signal:** `False` in the selected queue row.

## Scope

- Fetch the exact locked crates.io archive from Cargo's registry cache and verify its SHA-256 against the LiveKit Cargo.lock record.
- Validate package identity, upstream repository, original and normalized manifests, raw Cargo license value and Cargo VCS metadata.
- Reject unsafe archive paths, duplicate paths, links, special members and reparse points.
- Preserve both package-local license candidates.
- Read the immutable source commit from `.cargo_vcs_info.json`, fetch that exact commit from `nox/serde_urlencoded`, and crosswalk every non-generated published file by byte size, SHA-256 and Git blob SHA-1.
- Classify generated Cargo metadata separately. Preserve the exact source commit and package path from Cargo's VCS metadata; do not infer a tag or signature status.
- Capture pinned source license probes and hash every exported evidence file.
- Keep raw `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`. Do not normalize it to SPDX `OR`, close the review row, or claim license compatibility or redistribution approval.

## Upstream license wording

The upstream README describes Apache-2.0 or MIT as available at the recipient's option. The workflow captures the README and both package-local license texts from the exact Cargo-pinned commit. This is source evidence for review, not a legal decision.

## Validation

The dedicated Windows workflow runs `cargo fetch --locked`, PowerShell parser checks, positive and negative archive fixtures, archive checksum verification, source Git blob crosswalk and evidence manifest generation. Exact workflow results and the resulting artifact digest will be recorded here after CI reports them.

## Current acceptance boundary

P0.93 is an evidence-capture task only. The P1 package-review row remains OPEN after engineering evidence is complete. The project-owner P0.83 decision for repository-owned workspace packages remains a separate blocked task. Physical P0.2/P0.3 Windows acceptance is not addressed by this dependency evidence task.
