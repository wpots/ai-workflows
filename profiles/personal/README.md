# Personal profile — DEV-001

First implementation slice. Run the dedicated script with bash; the proposed unified --profile interface is deferred to avoid altering the existing default sync behavior. No GitLab changes. Existing public baseline rules are reused; this does not approve any new publication from private upstream.

Acceptance checks: dry-run changes no files; real sync installs all listed files; CONVENTIONS.md remains unchanged; repeat sync is idempotent; no private plugin configuration is installed; all adapter rule references resolve. Existing unrelated files remain untouched. Existing generated adapter paths are overwritten intentionally; review dry-run and git diff.

Not included: GitHub-specific skills, plugin packaging, full upstream audit, automated freshness enforcement. Runtime fixture validation passed: bash syntax, dry-run no writes, installation of 13 assets plus revision stamp, preservation of CONVENTIONS.md, byte-identical repeat sync, and no .claude installation. The script was reconstructed from the fetched PR content in a local fixture repository; actual checkout validation remains pending because github.com DNS was unavailable. Fixture rule and adapter contents were placeholders, not the real upstream files.
