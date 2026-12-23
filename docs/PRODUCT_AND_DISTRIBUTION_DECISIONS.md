# Product and Distribution Decisions

**Status:** Owner-approved direction for V1, recorded 2026-12-23.
**Project:** meowCord
**Copyright notice:** Copyright © 2027 Armanpreet Singh

This document records the product, licensing, and beta-distribution decisions approved by the project owner. It does not claim that the backend, invitation service, or complete desktop application has been implemented.

## 1. Product scope

meowCord is a lightweight, Windows-first, audio-first voice communication app for small gaming groups and lower-spec hardware.

| Area | V1 decision |
|---|---|
| Platform | Windows 10/11 first; mobile only after Windows is reliable |
| Communication | Group voice rooms; two-person calls use the same room model |
| Room capacity | Two to four participants, maximum four |
| Identity | Guest-first; no mandatory accounts |
| Display name | Chosen by the guest and remembered locally |
| Participant identity | Temporary room-session identity issued by the backend |
| Persistent user data | Local preferences; temporary room and participant state |
| Social features | No friends list, DMs, profiles, or global presence in V1 |
| Messaging | Voice-only in V1; temporary room messages may be reconsidered for V1.1 |
| Backend | Minimal Axum/Tokio service for invitation validation, room coordination, and short-lived LiveKit tokens |
| Media | LiveKit SFU; no custom P2P mesh or participant-hosted media server in V1 |

The repository currently contains proof-of-concepts. These decisions define the target product and do not imply that a production client, backend, or token service has been implemented.

## 2. Project source license

The project owner selected the **MIT License** for original MeowCord-authored source code, documentation, and both repository-owned Windows proof-of-concept packages.

- Copyright holder named by the project owner: **Armanpreet Singh**.
- Copyright notice: **Copyright © 2027 Armanpreet Singh**.
- The root LICENSE file contains the MIT grant.
- Both PoC Cargo packages declare the SPDX license expression MIT and carry package-local copies of the MIT notice for package-review evidence.
- Source inspection, forks, modification, and redistribution of original MeowCord code are governed by the MIT License.
- This project license does not relicense Slint, LiveKit, WebRTC, or any other third-party component. Their own license and notice terms remain applicable.

The MIT grant is a source-code license, not the control used to restrict access to the official beta service. A public MIT-licensed client can be forked or configured to work with other infrastructure; the invitation policy below governs the official MeowCord beta service only.

## 3. Slint framework license route

For distribution of the desktop application that integrates Slint 1.19.1, the selected framework route is the **Slint Royalty-free Desktop, Mobile, and Web Applications License, version 2.0**:

https://slint.dev/legal/royalty-free/2.0/

The versioned Slint 1.19.1 source tree contains this license at:

https://github.com/slint-ui/slint/blob/v1.19.1/LICENSES/LicenseRef-Slint-Royalty-free-2.0.md

This route is separate from the MIT license for MeowCord-authored code. It permits the Slint framework to be distributed as part of a desktop, mobile, or web application, subject to its conditions. It does not cover embedded-system use or distribution of Slint by itself, and it does not permit an application that exposes Slint APIs.

### Required attribution before binary distribution

At least one of the following must be present before distributing an application binary that uses Slint under this route:

1. Display Slint's AboutSlint widget in an About screen or dialog accessible from the application's top-level menu. If the application has no such screen or dialog, display it in the splash screen.
2. Display the Slint attribution badge so it is easily found on a public webpage, preferably the page where application binaries are downloaded.

**Implementation target:** use the AboutSlint widget in the application's top-level About dialog. Until that UI exists, a public download webpage may use the Slint attribution badge as the distribution-time route. Do not distribute official beta binaries unless at least one route is actually in place.

Preserve Slint's own license notices and all third-party notices. Do not describe the MIT project license as covering the Slint framework.

## 4. Public distribution and invite-only participation

| Activity | Access |
|---|---|
| Visit the website | Public |
| Download from GitHub Releases | Public |
| Inspect the source repository | Public |
| Create an official beta voice room | Invitation required |
| Join an official beta voice room | Invitation required |
| Obtain official LiveKit tokens | Authorized participants only |

The invitation check must happen in the trusted backend before room creation, room joining, or LiveKit token issuance. The desktop client must never contain the LiveKit API secret. Tokens must be short-lived, limited to the intended room, and restricted to the participant's required permissions.

The invitation-code format, expiry, revocation, rotation, and room-owner controls are not yet specified. Do not invent these details in implementation or documentation.

Public downloads and public source do not mean public access to official beta rooms. Conversely, the invitation policy does not restrict rights granted by MIT to independent forks or self-hosted deployments.

## 5. Infrastructure and cost constraints

The selected architecture direction is hybrid and free-tier-first:

- Axum/Tokio handles invitation validation, room coordination, and short-lived token issuance.
- LiveKit SFU carries voice media.
- Display names and user preferences stay local where practical.
- A persistent database is not required for the initial V1 design.
- Do not add a paid database or paid analytics by default.
- Do not enable automatic paid upgrades or silently incur charges.
- Monitor free-tier usage, enforce quotas, and fail gracefully when a quota is exhausted.

Exact providers, deployment, quota monitoring, alerting, and the user-visible behavior at quota exhaustion remain open decisions.

## 6. Explicit V1 exclusions

- Mandatory registration or email/password accounts.
- Friends, friend requests, user profiles, global presence, and direct messages.
- Persistent chat history or a general social backend.
- Public room discovery, multi-room communities, and rooms larger than four participants.
- Custom P2P mesh, host migration, or participant-hosted media servers.
- Mobile implementation before Windows acceptance and reliability are established.

## 7. Remaining acceptance and implementation work

1. Complete P0.3 using two independent Windows clients: real room join, microphone publication, bidirectional audible playback, mute propagation, and teardown/device lifecycle.
2. Pass P0.4 combined GUI, runtime, and voice acceptance.
3. Complete P0.83 package metadata and inventory verification for the approved MIT decision.
4. Implement the official invitation and short-lived token flow in the backend.
5. Implement the Slint attribution route before distributing binaries.
6. Select providers and define free-tier quota/exhaustion behavior.
7. Set measurable low-spec performance targets and collect Windows measurements.
8. Prepare public website and GitHub Releases while keeping official beta room participation invitation-gated.

The 839-row third-party dependency review queue and native/WebRTC notice review remain separate work. Captured evidence is not legal clearance or proof that every dependency is compatible with the chosen distribution model.
