# Chore: run-checks Runs What The CI v4 `verify` Job Runs

## Status

<!-- draft | ready | in-progress | done -->

done

**The gate is met.** This item waited for DEV-655 slice 1 to merge in
`greenberrynl/config/ci-components`. Read 2026-10-21:
- **The gate.** Slice 1 merged as ci-components !11 on 2026-10-15. Slices 2–6 of
  DEV-655 merged after it.
- **pnpm.** The pnpm variant merged as !19 (2026-10-16) and !20 (2026-10-19).
- **Release.** `4.0.0-rc.1` was tagged on 2026-10-19.
- **The input.** `templates/node-npm.yml` and `templates/node-pnpm.yml` declare
  the same `scripts` input: `type: array`, default `[lint:check, type-check,
  test]`.

The facts below from 2026-10-13 still hold. What changed since is in Technical
Notes, under "Re-read 2026-10-21".

Re-evaluated 2026-10-13 against CI v4 (`greenberrynl/config/ci-components`,
pre-release). The old blocker was the question of how a CI job's `script:` line
maps to a local command. v4 makes the answer a contract instead of a parse:

- `verify` is the only merge-gating job in the `node-npm` and `node-pnpm`
  components.
- It runs `<pm> run <name>` for each entry of its `scripts` input, with the
  default `[lint:check, type-check, test]`, after `npm ci` (or the pnpm
  equivalent).
- ADR-0004 makes the Husky pre-push run the same list.
- The v4 brief says no component contains its own lint or test command.

Building against v3 now would be throwaway work, for three reasons:

- 73 active projects still include `greenberrynl/config/ci`, 54 of them on
  `version/2.0.0`.
- The v3 branches move: `version/3.1.1` moved twice on 2026-10-13 alone.
- v3 gets no new features.

The GitLab CI lint API (`ci/lint?dry_run=true`) is no source either. It only
simulates a push to the default branch, so MR-only jobs are missing from its job
list (ADR-0009). It returns no image, and it needs a token.

History: readiness pass 2026-07-29 blocked this item on the CI-job-to-command
mapping. The rewrite above removes that question.

## Priority

medium

## Summary

`skills/run-checks` takes its command list from the project's CI v4 `verify`
include, so that "green locally" means "green in CI". Projects still on
`config/ci` keep the convention sweep, labelled as approximate.

## User Story

As a developer running the checks before pushing, I want the sweep to be the
exact list CI's `verify` job will run, so that a passing local run is a real
signal and a missing script fails here instead of in the pipeline.

## Acceptance Criteria

- When `.gitlab-ci.yml` includes `ci-components/node-npm@<version>` or
  `ci-components/node-pnpm@<version>`, `skills/run-checks` reads the include's
  `inputs.scripts`, or the component's documented default when the input is
  absent. It runs `npm run <name>` or `pnpm run <name>` for each entry, in that
  order, and reports `CI parity: exact (ci-components <version>)`.
- A name in that list that `package.json` does not define is reported before
  anything runs, as the failure the `verify` job will produce.
- When `.husky/pre-push` exists, names that appear in only one of the two lists
  are reported as drift.
- Jobs the project defines itself in `.gitlab-ci.yml` (not from a component) are
  listed as `project job, not covered`, with their `script:` lines. They are
  never run.
- When the project includes `greenberrynl/config/ci` instead, the skill keeps
  today's convention sweep and reports `CI parity: approximate (config/ci
  <ref>)`. It does not parse that repository's jobs.
- Without a `.gitlab-ci.yml`, the skill keeps the convention sweep and reports
  `no CI config found`.
- The skill never asks how to map a job, never pulls a CI image, and never runs
  `apk add` or anything else from a job's `before_script`.
- The sustainability guidance holds: the full sweep runs once at the boundary,
  with targeted scopes while iterating.
- The summary table gains the parity line and, where relevant, the drift and
  `project job, not covered` lines.
- `commands/run-checks.md` says the same as the skill, and its generated prompt
  is regenerated.
- An eval case under `evals/run-checks/` covers the v4 path: an include with
  `scripts: [lint:check, test]` produces exactly those two runs plus the parity
  line. Follow `evals/README.md`; tag it `needs-scaffold` if it needs a fixture.
- A changelog fragment `changelog.d/changed.run-checks-ci-parity.md` records the
  change.

## How to verify

- [x] `node --test scripts/test-run-checks-ci-parity.mjs`: 10 tests pass. They
      cover each case:
      - no `.gitlab-ci.yml`;
      - `node-npm` with a flow `scripts` list;
      - `node-pnpm` with a quoted block list and the `@{sha}` pin;
      - the default list when the input is absent;
      - a missing script;
      - pre-push drift (`npm run -s build`, `npm test`);
      - a `scripts` input that is a variable;
      - a `config/ci` include with its ref and project jobs, including a
        multi-line command and a hidden `.only-mr` template;
      - a `local:`-only include;
      - a lockfile that disagrees with the component.
      `scripts/validate-ai-instructions.sh` now runs this file, so the
      pre-commit hook and the CI job do too.
- [x] **The extractor on real files.** Run from the skill directory:
      `node skills/run-checks/scripts/ci-parity.mjs <dir>`.
      - **v4.** A scratch directory with ci-components'
        `tests/fixtures/consumers/npm-clever-storybook/.gitlab-ci.yml`, plus
        client project B's `package.json` and `.husky/pre-push` from `development`, gives:
        - `parity: "exact"` and `CI parity: exact (ci-components {sha})`;
        - `scripts` `lint:check, type-check, test` (`scriptsSource: "default"`);
        - no missing scripts, and empty pre-push drift on both sides.
      - **v3.** client project B's real `.gitlab-ci.yml` gives
        `CI parity: approximate (config/ci version/3.1.1)`, with `type_check`
        (3 script lines) and `storybook_test` as project jobs, both
        `extends: .only-mr`.
      - **This repo** gives `CI parity: approximate (no ci-components or
        config/ci include)` and its five jobs.
- [x] **Eval case `run-checks-1`, base against branch.**
      Command: `claude plugin eval <checkout> --case run-checks-1 --runs 2
      --ablation none --no-publish --trust-plugin --judge-model sonnet`.
      - **On this branch:** 2/2 pass, $0.37. The response plans
        `npm run lint:check` then `npm run test`, says why nothing else runs,
        and gives `CI parity: exact (ci-components 4.0.0-rc.1)`.
      - **On `main` with the case copied in:** 0/2.
        - The old skill plans `lint:check`, `type-check`, `stylelint`, `test`
          and `build`.
        - It gives a free-form parity sentence instead of the line.
      - **Grader change.** A first branch run failed `a1` because the judge
        counted `node ci-parity.mjs` and `git rev-parse` as extra checks.
        `a1` now says read-only helper commands do not count.
- [x] `node scripts/validate-skills.mjs`: no errors.
      `bash scripts/generate-adapters.sh` regenerated
      `.github/prompts/run-checks.prompt.md` from `commands/run-checks.md`.
- **Not checked on a project that really uses v4.** None does yet: client project B is still
  on `config/ci` 3.1.1, and the client project A pilot on `4.0.0-rc.1` has not merged its
  include. The first run of `run-checks` there is the live proof.

## Technical Notes

Sources in `greenberrynl/config/ci-components` (project 87395123, read
2026-10-13; re-read before building, the repository is pre-release):

- `README.md`: the include form is `component:
  $CI_SERVER_FQDN/greenberrynl/config/ci-components/<component>@<version>` with
  `inputs:`.
- `docs/backlog/DEV-655-feat-node-npm-1-verify-job.md`: the `verify` job
  (`stage: test`, `image: node:<node_version>`). It checks the names first, then
  runs `npm ci --no-audit --no-fund`, then one `npm run <name>` per entry.
- `docs/adr/` ADR-0004 (pre-push runs the same list) and ADR-0009 (`dry_run`
  simulates a push only).
- `docs/plan/ci-v4.md`, `docs/project-spec.md`: the component list and what
  comes after 4.0.0 (browser tests DEV-666, Payload migration check DEV-687,
  among others). A later component that gates the MR extends this item.

Read the include with a small, bounded extractor. Find the
`component: …/ci-components/node-(npm|pnpm)@` line, then the `scripts:` list
under its `inputs:`. Do not build a YAML evaluator. When the include uses a
variable or a `local:` file the extractor cannot resolve, say so and fall back
to the approximate path. `skills/greenberry-maintenance/scripts/collect_gitlab.py`
has the same bounded style for `config/ci` includes.

The default list uses `lint:check`, while today's convention sweep runs `lint`.
The v4 path takes the names from the list and never renames them.

GitHub Actions is out: Greenberry projects run on GitLab.

The first consumer is the client project B canary (DEV-659). Use it for `How to verify` once
it is on v4.

Re-read 2026-10-21, after the gate was met:

- **No project consumes v4 yet.** client project B's `.gitlab-ci.yml` on `development` still
  includes `greenberrynl/config/ci` at `version/3.1.1`. ci-components !26
  (DEV-675) starts the pilots with client project A on `4.0.0-rc.1`. For `How to verify`,
  use a scratch project whose `.gitlab-ci.yml` is a copy of a fixture consumer
  in ci-components, such as `tests/fixtures/consumers/npm/.gitlab-ci.yml` or
  `pnpm/.gitlab-ci.yml`, with a `scripts:` input added. Use the client project A project
  instead once its v4 include has merged.
- **Pin forms.** The fixture consumers pin the component as `@{sha}`, a
  placeholder that the ci-components harness fills in. Real consumers pin a tag
  such as `@4.0.0-rc.1`. The extractor takes everything after `@` as the version
  and reports it as written. It does not validate the version.
- **Inputs the local sweep ignores.** DEV-655 added inputs after slice 1, and
  none of them changes which scripts run:
  - `verify_paths`: CI skips `verify` when no changed file matches. The local
    sweep always runs the full list.
  - The `packageManager` guard: CI runs the npm version that `package.json`
    pins. The local sweep uses the npm on the machine.
  - `coverage_regex`, `junit_report` and `coverage_report`: these only shape the
    CI job's output.
  Name none of these in the parity line.

## Out of Scope

- Parsing `greenberrynl/config/ci` (v2/v3) jobs, or a mapping table for them.
- Running CI containers locally (act, gitlab-runner exec).
- Changing CI configuration, or anything in `ci-components`.
- `.github/workflows/`.

## Related

- [../../skills/run-checks/SKILL.md](../../skills/run-checks/SKILL.md)
- [../../commands/run-checks.md](../../commands/run-checks.md)
- `docs/pipeline-map.md` gap 3: the pipeline-triage skill that waited on this
  item is superseded (2026-10-15). This item is the prevention side.
- https://gitlab.com/greenberrynl/config/ci-components — CI v4, DEV-650
- MR: https://gitlab.com/greenberrynl/config/ai-workflows/-/merge_requests/262
