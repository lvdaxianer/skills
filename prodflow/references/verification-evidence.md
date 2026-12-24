# Acceptance Evidence Protocol

## Evidence Directory

Each run stores under `.product/runs/<runId>/` in the project:
- `contracts.json`: one verification contract per acceptance criterion;
- `verification/evidence/*.json`: command, API, browser, or smoke evidence;
- `verification/verification-bundle.json`: final gate result, evidence references, version binding, and hash.

Runs involving RSI context must also store in `contracts.json` or corresponding evidence:
- `snapshotId`: snapshot actually read by this Worker, development, or test;
- `sourceHash` and `contentHash`: confirm global/project/current sources and injected content have not drifted;
- `provider` and `injectionMethod`: file, Prompt, or MCP;
- `manifest` reference: to restore the same snapshot and verify item evidence;
- `eventId` of feedback events: to link failures, near misses, and human feedback to project fact sources.

An RSI injection missing `snapshotId`, hashes, or `manifest` can only be marked `INCONCLUSIVE` — never claim "context injected successfully". When a Provider Adapter returns `fallback`, record the fallback reason and the method actually used in the evidence too.

## Required Fields

| Type | Must Save |
| --- | --- |
| `command` | Command, expected, actual, exit code, status, commit/release |
| `api` | API summary, expected, actual, status, commit/release |
| `browser` | Page URL, action log, page assertions, screenshot reference, expected, actual, status, commit/release |
| `smoke` | Command, exit code, expected, actual, status, commit/release |

Page evidence should also save trace, console/network summaries, and download checksums whenever possible. Without screenshots, URL, actions, or assertions, never mark success.

## Result Semantics

- `FAILED`: evidence clearly fails.
- `INCONCLUSIVE`: evidence is missing, version binding mismatches, or binding to the current version cannot be established.
- `VERIFIED`: every acceptance criterion has complete, passing evidence bound to the current commit/release.

Only `VERIFIED` may proceed to final audit and deployment decision. The bundle file carries its own SHA-256 content hash to confirm at handoff time that contents were not replaced.
