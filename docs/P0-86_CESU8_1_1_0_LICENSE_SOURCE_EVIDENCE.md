# P0.86: cesu8 1.1.0 Archive and Pinned Source Evidence

**Status:** Merged; engineering evidence complete, human license review open. PR [#105](https://github.com/armanpreet-singh/meowCord/pull/105) merged as `a3ea480dbfb0504a6e322f1cc838f7a54fb387f6` after exact-head Dependency License Inventory, LiveKit Windows MSVC and MergeGuard checks passed. The final inventory artifact was independently SHA-256 and ZIP verified, and the complete archive/source evidence was checked.

**Branch:** `audit/p0-86-cesu8-1-1-0-archive-source-evidence`

**Base:** PR #104 documentation reconciliation merge commit `e492baec919533b6542e5ef26ae53a907bf53a8a`.

## 1. Exact queue and package identity

| Field | Value |
|---|---|
| Project | `livekit-windows` |
| Package | `cesu8` |
| Version | `1.1.0` |
| Cargo.lock SHA-256 | `6d43a04d8753f35258c91f8ec639f792891f748a1edbd759cf1dcea3382ad83c` |
| Published archive size | 10,555 bytes |
| Original Cargo license value | `Apache-2.0/MIT` |
| Review priority/category | `P1 / LEGACY_SEPARATOR_SOURCE_TEXT` |
| Package-local notice candidate | `COPYRIGHT-RUST.txt` |
| Notice SHA-256 | `5ca77347e58205d3b543c04a9c5bdd11d20a9f3108a7b246640edffa999b5f35` |
| Current review state | `OPEN` |

The exact archive SHA-256 was independently computed from the uploaded CI artifact and equals the LiveKit Cargo.lock checksum. The archive contains seven files:

` .gitignore`, `.travis.yml`, `COPYRIGHT-RUST.txt`, `Cargo.toml`, `README.md`, `src/lib.rs`, and `src/unicode.rs`.

The published archive contains **neither** `.cargo_vcs_info.json` nor `Cargo.toml.orig`. The exporter must record that absence and must not invent an archive-derived VCS commit or path. `Cargo.toml` itself is a source package manifest in this release: its Git blob matches the upstream source.

## 2. Immutable source identity evidence

The upstream repository is `emk/cesu8-rs`. Its commit `f18962a9de5189f21600b7ff2898845157df4447` is the version-change commit dated 2016-05-15 with message `v1.1.0: Add Java "Modified UTF-8" support, and fix bug`.

Because the crate has no Cargo VCS metadata, this commit is treated as a **source identity candidate established by full-file matching**, not as metadata taken from the archive. The Git tree at that immutable commit has the package files at repository root. All seven published files match the Git blob SHA-1 values at this commit:

| Published file | Bytes | Archive SHA-256 | Upstream Git blob SHA-1 |
|---|---:|---|---|
| `.gitignore` | 20 | `c1e953ee360e77de57f7b02f1b7880bd6a3dc22d1a69e953c2ac2c52cc52d247` | `4fffb2f89cbd8f2169ce9914bd16bd43785bb368` |
| `.travis.yml` | 528 | `54b629f18a31fc4dfa0baec0177acc8627e5420a5e0c223af39d2a57ddafd7fb` | `0ea001b616879a4339ed8ebe4c2f89d7472830d3` |
| `COPYRIGHT-RUST.txt` | 17,426 | `5ca77347e58205d3b543c04a9c5bdd11d20a9f3108a7b246640edffa999b5f35` | `52039ea7e5734462f2989ef7f30ebbaf80fef949` |
| `Cargo.toml` | 505 | `78e66dd24c12e0ac858e7524cdd7d51d1eee753c1e9c32e5b915dc9f1d767870` | `0d8bd9a572fc68998df4709fce2db857e77239bc` |
| `README.md` | 1,475 | `4fcc5d9b5db444ad3c33c79aebe18de4fa6351982646da0b78830fbad67f9e8f` | `161f8652a254442a595af73d1563bcfde2579193` |
| `src/lib.rs` | 16,846 | `402f647c80ccaa86f43a5571cc081aa66777d2a538ce9d9dc52a7e588ef137c9` | `7fac5ffbe9a60c9604e8e3d990cc86b8bfbee249` |
| `src/unicode.rs` | 1,381 | `66cc902b4dd323cef600890b6cd99186592919b03e55e3535adf0c5b95a8ce45` | `a236d310d247939111a5df2f8a8e83f002a4b9bc` |

The archive and source exporter must reproduce this complete 7/7 crosswalk using size, SHA-256 and Git blob SHA-1 before the source identity is treated as verified by automation. The source commit basis will be recorded separately from archive metadata.

## 3. Capture and verification requirements

The P0.86 scripts:

1. Locate the exact `cesu8-1.1.0.crate` in Cargo's registry cache and verify its SHA-256 against the unique LiveKit Cargo.lock row.
2. Validate archive member roots and paths, reject duplicate members, traversal and non-regular member types, then extract the package.
3. Verify the published package name, version, repository and raw license value in `Cargo.toml`. Validate `Cargo.toml.orig` only if a future archive actually includes it.
4. Record the absence of `.cargo_vcs_info.json`; do not fabricate `VcsCommit` or `path_in_vcs` values.
5. Inventory all seven archive members and preserve the exact `COPYRIGHT-RUST.txt` candidate.
6. Crosswalk all seven published files to `emk/cesu8-rs@f18962a9de5189f21600b7ff2898845157df4447` by byte size, SHA-256 and Git blob SHA-1.
7. Probe repository-root license and README context at the same immutable commit.
8. Test positive archive capture and negative cases for checksum drift, raw license metadata drift and a missing notice candidate.

## 4. License interpretation boundary

The original Cargo string `Apache-2.0/MIT` is retained verbatim as `UNRESOLVED_LEGACY_SLASH`. The existing `COPYRIGHT-RUST.txt` wording offers Apache 2.0 or MIT at the user's option for marked Rust-derived material. The notice also includes third-party material, so this is not a blanket conclusion that every `cesu8` file is offered under either license.

P0.86 does not rewrite the Cargo metadata to SPDX `OR`, select a license option, close the P1 queue row or approve redistribution. The queue row remains OPEN pending review of the exact published archive, complete source crosswalk, notice scope and actual grant.

Exact-head Dependency License Inventory [50273220946](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220946), LiveKit Windows MSVC [50273220987](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220987), and MergeGuard [50273220966](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220966) all passed on PR head `f9edee2f2969a79fa2f16221872b27f1337648fa`. PR [#105](https://github.com/armanpreet-singh/meowCord/pull/105) merged as `a3ea480dbfb0504a6e322f1cc838f7a54fb387f6`.

The final Dependency License Inventory artifact [17216687651](https://github.com/armanpreet-singh/meowCord/actions/runs/50273220946/artifacts/17216687651) is 18,377,871 bytes with SHA-256 `3127992735b1acc061d56f0063c04de30da3be1967758acaec9df6d5932a2b23`. The downloaded ZIP matched GitHub's digest and passed ZIP integrity. The embedded 10,555-byte crates.io archive matches the LiveKit Cargo.lock checksum exactly. All seven archive files match the pinned upstream commit by byte size, SHA-256 and Git blob SHA-1. The source crosswalk records all seven rows as `True`; the `COPYRIGHT-RUST.txt` candidate matches its queue SHA-256. The archive's lack of `.cargo_vcs_info.json` and `Cargo.toml.orig` is explicitly preserved in the evidence.

P0.86 is complete as engineering evidence capture only. The P1 queue row remains OPEN. No SPDX `OR` rewrite, license selection or redistribution approval is made.
