# Upstream synchronization and personal distribution

## Policy
GitLab remains authoritative for reusable upstream content. GitHub owns personal deviations. Never blindly mirror private history, files, customer data, credentials, or internal links. Existing public files are not proof of publication authorization. Default deny for new upstream content; review content, dependencies and licensing before pushing even a draft PR.

## Procedure
1. Compare upstream and downstream revisions in a private working environment.
2. Classify each changed path as upstream-managed, downstream-managed, adapted or excluded. Unclassified paths are blocked.
3. Review publication safety and dependency closure. Preserve downstream-owned files. Three-way reconcile adapted files against the last reviewed baseline.
4. Open a GitHub PR with reviewed paths, deviations, source revision (where safe to disclose), and test evidence. Never publish private diffs or logs.
5. Update the manifest only for verified coverage; a partial sync must not advance a full-sync baseline.
6. Verify personal project adoption, including repeat sync, preserved CONVENTIONS.md, valid references, and absence of private marketplace dependencies.

## Implementation plan
- Inventory current public files and existing deviations; establish a reviewed baseline.
- Implement a GitHub-only personal profile with GitHub Issues/PR routing and a personal Claude distribution.
- Extend sync and freshness tooling to handle the profile and protect downstream-owned files.
- Test dry-run, idempotency, reference closure, and exclusion of private dependencies.
- Pilot on Power Plan issue #10 and draft PR #12; do not merge incomplete adapters as a completed sync.

Proposed interface (not implemented): `./scripts/sync.sh --profile personal --project <path>`.

No GitLab changes are required. The manifest is policy metadata, not an enforced security control until validation tooling is implemented.
