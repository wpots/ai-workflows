# Personal AI workflows

This is the intentional GitHub downstream profile (DEV-001). CONVENTIONS.md is project-owned. AGENTS.md and CLAUDE.md are generated adapters; rules/ contains the selected baseline. No private marketplace, hooks, global skills or company integrations are installed by this profile. GitHub-specific skills and upstream freshness integration are separate follow-up work.

From the downstream checkout run `bash scripts/sync-personal.sh --project /path/to/project --dry-run`, then repeat without --dry-run. Review the diff before committing. Existing unrelated files are not deleted. The tracked .ai-workflows-personal-revision records the source commit.
