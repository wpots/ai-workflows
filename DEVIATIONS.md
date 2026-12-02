# Intentional downstream deviations

GitLab is the upstream source for reusable workflows. This GitHub repository is a separately maintained personal distribution, not an exact mirror. No downstream-only change is automatically backported.

| ID | Scope | Rationale | Sync treatment | Backport |
|---|---|---|---|---|
| DEV-001 | Personal project profile | Support independent GitHub projects without company infrastructure | Downstream-owned profile; review shared logic changes | No |
| DEV-002 | GitHub Issues and pull requests | Replace Jira/GitLab-specific operations for personal projects | Adapted skills and commands; reconcile upstream changes | No |
| DEV-003 | Plugin and project settings | Avoid private marketplace dependencies and company-specific hooks | Downstream-owned configuration | No |
| DEV-004 | Publication filtering | Prevent disclosure of private company or customer information | Explicit allowlist and review before publication | No |

These entries describe intended deviations, not completed implementations. Record affected paths, tests and implementation status as each deviation lands. Never modify GitLab to implement these deviations.
