# Sprint Planning Runbook

Canonical runbook for planning the **upcoming** sprint. The `sprint-planning`
skill on skill-aware tools (Claude, Codex) wraps this runbook; Copilot
and other prompt-first tools should follow these steps directly.

Goal: turn what the tracker has scheduled for the next sprint into a single,
decision-ready planning document — spillover carried in from the closed sprint,
a dependency map, a realism check against velocity and capacity, and a proposed
execution order — and bring the supporting docs in line (create the missing
ones, flag the mismatched ones, mark the planned BLIs). The issue tracker is
read-only throughout — never edit issues, transitions, or comments.

This flow is **forward-looking only**. It does not re-run the retrospective:
the just-closed sprint's `close-sprint` output (changelog + gaps document) is an
**input** here, not something this flow reproduces.

## Safety

- **Never** mutate the issue tracker (no comments, transitions, edits,
  assignments, fixVersion, sprint field, story points). Sprint assignment and
  story points are set by the user in the tracker; this flow only **validates**
  them and marks the local docs.
- **Never** run `git commit` — the user commits themselves.
- **Write docs on the `development` branch** (the project's main integration
  branch), never on a feature branch — BLIs and the planning document are
  integration docs. Switch before writing anything (see Phase 0).
- **"Planned for Sprint N" is a note in the BLI, not a tracker mutation.** It
  goes under the status value and never replaces it. If a ticket is not yet
  assigned to the sprint in the tracker, **flag it** — do not assign it.
- Flag, do not fix: doc ↔ tracker mismatches are surfaced, never silently
  rewritten.
- Stop and ask when a ticket is ambiguous or empty; do not invent scope.

## Inputs

Ask the user at start (one question at a time):

1. Target sprint name or id (e.g. `Sprint 8`) — the sprint being planned.
2. Assignee email — whose tickets to plan in detail (default: the configured
   tracker user; verify with `jira me`).
3. Tracker project key (`CONVENTIONS.md` § Tooling, else backlog filenames, e.g. `ACME`).
4. The just-closed sprint's gaps document (default: `docs/sprint-<N-1>-gaps.md`)
   and changelog (`docs/sprint-<N-1>-changelog.md`) — the spillover and velocity
   source. If `close-sprint` has not run yet, say so and offer to run it first;
   never reconstruct the retrospective inside this flow.
5. Available working days this sprint (default: ask — the realism check needs a
   capacity number; the user's own working pattern is the source of truth).

## Phase 0 — Preconditions (tracker + branch)

### Tracker connection is mandatory

A live connection to the issue tracker is a **hard precondition**. Planning on
local docs alone produces a plan against stale scope — do not do it. CLI first:

1. The tracker **CLI** (`ankitpokhrel/jira-cli` for Jira — verify with
   `jira me`; recipes in `skills/service-cli/references/jira.md`).
2. The tracker's **connector** only when the CLI is not installed and cannot
   be installed now — say so in the recap.

If neither connects, **stop** and help the user get connected (Jira CLI:
`brew install ankitpokhrel/jira-cli/jira-cli` then `jira init`; connector:
authenticate it in claude.ai). Never silently fall back to local-only planning.

### Work on the `development` branch

Planning writes BLIs and the planning document — integration docs, not feature
work. Before writing anything, switch to the **`development` branch** (the
project's main integration branch) and pull the latest, so the docs land there
and not on whatever feature branch is checked out:

```bash
git rev-parse --abbrev-ref HEAD     # current branch
git switch development
git pull --ff-only
```

If the working tree is dirty, **stop and ask** before switching — never stash or
discard the user's uncommitted work. If `development` is not the project's main
integration branch, use the actual integration branch instead.

## Phase 1 — Fetch the next sprint's tickets (read-only)

Fetch the full sprint (to see the whole, for dependencies) and the subset on the
user's name (to plan in detail). With the CLI:

```bash
jira sprint list --plain                          # confirm the target sprint name
# whole sprint — for the dependency picture
jira issue list --plain --no-truncate \
  --jql 'sprint = "Sprint 8" AND project = ACME'
# the user's own tickets — planned in detail
jira issue list --plain --no-truncate \
  -a "<assignee-email>" \
  --jql 'sprint = "Sprint 8" AND project = ACME'
jira issue view ACME-XX --plain                    # per-ticket: AC, links, parent
jira issue view ACME-XX --raw                      # issue type, parent, Flagged, story points
```

Without the CLI, query the same JQL through the connector and request status,
assignee, issue type, parent/epic, the Flagged field, story points, description
+ acceptance criteria, and **linked issues** (blocks / is-blocked-by).

Capture per ticket: key, summary, assignee, status, issue type, parent/epic,
Flagged, story points, AC, and links. Tag each as **mine** (user's name) or
**other**. The raw view is the API JSON: Flagged and story points sit under the
custom-field ids the CLI config names (`issue.fields.custom`), and a flagged
ticket carries `Impediment`.

**Ready check per story.** Hold every story in the sprint, mine and other,
against `rules/ticket-flow.md` § Definition of Ready, and note per story the
lines it fails. Bugs, tasks and support tickets are not held against it. A story
without story points fails the Size line and goes to refinement with the other
unsized tickets (Phase 4); its other failing lines go with it. The failing
stories are flags awaiting a user decision (Phase 6, Output); the tracker stays
untouched.

## Phase 2 — Spillover carry-in and dependency map

1. **Carry-in.** Read the closed sprint's gaps document (Phase 0 input). Pull the
   `Spillover` items (`partial`, `spillover`, `not-started`). For each, confirm
   whether it is now scheduled in the target sprint:
   - in the target sprint → fold it into the plan as carried-over work.
   - not scheduled but unfinished → flag as **unplanned spillover** (work
     continues but no sprint home).
2. **Restpoints for carry-in.** Compute the remaining load each carried-in
   ticket adds, from its current Jira status:
   - status **not** in `test` / `acceptance` → still has work → **1 restpoint**.
   - status **in** `test` / `acceptance` → effectively done, only verification /
     release left → **0 restpoints**.

   Restpoints feed the realism total in Phase 4. (`test` / `acceptance` are the
   project's workflow columns — adjust if the tracker labels these stages
   differently.)
3. **Dependency map.** For each **mine** ticket, list its `blocks` and
   `is-blocked-by` links. Resolve where each link points:
   - blocked-by a ticket **in this sprint** → an internal ordering constraint.
   - blocked-by a ticket **outside this sprint / not done** → an **external
     blocker** that can stall the user; flag it prominently.
   - blocks someone else's ticket → the user's work is on a critical path; it
     should land early.

## Phase 3 — Ground each ticket (docs + code-start)

For each **mine** ticket:

### 3a. Doc check (create missing, flag mismatches)

1. Locate the BLI: `docs/backlog/<KEY>-*.md` (also check `docs/refine/`,
   `docs/specs/`, `docs/plans/`).
2. **Missing doc** → create it from `docs/backlog/_template.md` per
   `rules/backlog.md`. Pre-fill Ticket, User Story, and Acceptance Criteria from
   the tracker. Note whether a **DB migration** is expected (project convention:
   every BLI states migration expectation).
3. **Existing doc** → compare its acceptance criteria against the tracker. If
   they diverge, **flag the mismatch** in the planning doc — do **not** rewrite
   the BLI silently. Material rewrites belong to refinement, not planning.

### 3b. Code-start check

Check whether work has **already started** on the ticket, so Phase 4 can
estimate the *remaining* effort rather than the full ticket:

```bash
git log --all --grep="<KEY>" --format="%h %s %an"   # commits referencing the key
git branch -a --list "*<KEY>*"                        # feature branch for the ticket
```

Inspect any matching branch / commits for partial implementation, then classify:

- `not-started` — no code, no branch. Full SP remaining.
- `started` — branch or scaffolding commits only. Most of the SP remaining.
- `partially-done` — substantial implementation already merged or in progress.
  Note what is left; remaining effort is well below the full SP.

Record the observed code state and a remaining estimate per ticket — this feeds
the realism total.

## Phase 4 — Capacity and realism check

Realism is measured against two anchors — report both:

1. **Velocity (empirical).** Sum the story points delivered in the just-closed
   sprint (from the changelog / tracker). This is the primary anchor.
2. **Capacity (theoretical).** The available working days this sprint (Input 5).
   When reasoning in time rather than points, apply a **×1.5 buffer** to
   estimates (established convention — people consistently under-estimate).

Then build the **planned load** and compare:

- For each fresh upcoming ticket, take its story points **minus** any progress
  from the Phase 3b code-start check — use the *remaining* estimate, not the full
  SP, for already-started work.
- Add the **restpoints** for carried-in spillover from Phase 2 (1 per ticket not
  in test/acceptance, 0 otherwise).
- The sum of the two is the **planned load**. Compare it to velocity: flag
  **over-commit** (load > velocity) or a notable **under-commit**, with the
  numbers.
- Sanity-check against capacity days; if velocity is missing or unreliable (e.g.
  first sprint, holidays), lead with the capacity estimate and say so.
- Call out any unsized ticket — it makes the load number untrustworthy.

### Unsized tickets → refinement document

**An unsized ticket never gets a row in the planning document's planned-tickets
table** — a table row implies a committed, sized piece of load, and an unsized
ticket has no trustworthy number. Instead, every ticket in the target sprint
with no story points in the tracker (query the whole sprint, not just the
user's) goes into `docs/sprint-<N>-refinement.md`, and the planning document
carries a single **reference line** pointing there (see Phase 6). This holds
even when the ticket is otherwise ready to work (e.g. a collector bug with BLIs
already written) — size it in refinement first, then it earns a planning row
next time.

Write `docs/sprint-<N>-refinement.md` as refinement-session input. It contains
a table per group — the user's own tickets (grounded against the codebase) and
other/unassigned tickets (indicative) — with columns:
`Ticket | Summary | Status | Proposed SP | Rationale`, using the team's
story-point scale. A story that fails another ready line (Phase 1) names that
line in its Rationale. Close with a short action list for the refinement session
(scope questions, split advice, tickets whose work already landed). The
proposals live **only** in this document — the tracker stays read-only; the
user carries them into refinement.

Consequence for the load math: unsized tickets contribute **0** to the planned
load (they are not in the table). Say so explicitly in the Realism section —
the load is a lower bound until refinement sizes them.

## Phase 5 — Proposed execution order

Order the user's tickets for efficient flow, with a one-line rationale per
decision. Order by, in priority:

1. **Dependencies first** — anything that blocks others, or that the user is
   blocked-by, comes first (unblock the critical path early; surface external
   blockers as risks, not as schedulable work).
2. **Group by shared surface / area** — cluster tickets that touch the same
   code, collection, or feature, to minimize context-switching.
3. **Risk / uncertainty** — pull high-uncertainty or migration-bearing work
   earlier so surprises surface while there is sprint time to absorb them.

## Phase 6 — Write the planning document and mark planned BLIs

Write `docs/sprint-<N>-planning.md` (alongside the changelog and gaps docs).
Skeletons for both output docs live at
`skills/sprint-planning/templates/planning-template.md` and
`refinement-template.md`. Use this structure:

- **Header** — target sprint, assignee planned in detail, when planned, and the
  velocity + capacity anchors used.
- **TL;DR — decide first** — the 2–4 things that gate the sprint (over-commit,
  external blockers, unplanned spillover, unsized tickets).
- **Planned tickets** — table: `Ticket | Title | SP | Code state | Remaining |
  Doc`. **Only sized tickets appear here.** Mark carried-in spillover and put
  their restpoints in the `Remaining` column.
- **Unsized → refinement** — directly under the planned-tickets table, one
  reference line naming the unsized tickets and pointing to the refinement doc,
  e.g. `De N ongeschatte sprint-tickets (ACME-248, …) staan met
  SP-voorstel in docs/sprint-<N>-refinement.md.` No SP, no row — just the
  pointer, so the reader knows where that scope went.
- **Dependency map** — internal ordering constraints and external blockers
  (Phase 2), with who/what blocks whom.
- **Realism** — planned load (remaining SP + restpoints) vs velocity vs capacity,
  with the over/under-commit verdict and rationale (Phase 4).
- **Proposed order** — the ordered list with per-item rationale (Phase 5).
- **Doc actions** — BLIs created, BLIs flagged for mismatch, migration
  expectations, and the stories that fail a ready line (Phase 1), each with the
  line it fails.
- **Local anchors** — the BLI / spec / code paths a reader should open.

Then, for each **mine** ticket confirmed scheduled in the target sprint, add
`Planned for Sprint <N>.` to the BLI's `## Status` as a note under the value;
the value (`draft`, `ready`, …) stays the first line. A status that still reads
`Planned for Sprint <N>.` from an earlier planning is `draft` with that note.
Planned BLIs stay in `docs/backlog/`.

Finally create the sprint folder, `docs/sprint-<N>/.gitkeep`, when it does not
exist yet. A BLI moves into it in the commit that sets it to `done`
(`rules/backlog.md` § Done Items Leave the Backlog), so `docs/backlog/` shrinks
while the sprint runs; `close-sprint` removes the `.gitkeep` once the folder
holds the delivered BLIs. When an earlier sprint's folder still holds only its
`.gitkeep` (a sprint that was never closed), name it in the summary instead of
removing it.

## Phase 7 — Review pause (stop here)

Print a summary: planning-doc path, planned load (remaining SP + restpoints) vs
velocity verdict, count of external blockers, count of already-started tickets,
count of BLIs created, count of mismatches flagged, count of stories that fail a
ready line, and any unplanned spillover.
Then stop. The document is the deliverable — do not edit the tracker.

After the review, offer the ready check over the sprint's planned BLIs
(`skills/backlog/references/ready-check.md`, or Phase 5 of
`commands/backlog.md`). Run it only on the user's yes.

## Output

End with a concise list of:

- The planning-doc path (`docs/sprint-<N>-planning.md`), and the
  refinement-doc path (`docs/sprint-<N>-refinement.md`) when unsized tickets
  exist.
- Planned load (remaining SP + restpoints) vs velocity/capacity verdict (over /
  under / on-track), and which tickets are already started in code.
- BLIs created and BLIs noted `Planned for Sprint <N>.` under their status.
- The sprint folder `docs/sprint-<N>/`, created or already present.
- Doc ↔ tracker mismatches flagged, and stories that fail a line of
  `rules/ticket-flow.md` § Definition of Ready with the line they fail (awaiting
  a user decision).
- External blockers and unplanned spillover that need a user/PO decision.
- The offer to run the ready check over the planned BLIs.
- Last, one `Next step:` line, from the first row that applies:

  | Outcome | Next step |
  | --- | --- |
  | The closed sprint has no gaps document | `close-sprint` |
  | Ready check not run | the ready check over the planned BLIs (`backlog`) |
  | A planned BLI not ready | its `Next step:` from the ready check |
  | Otherwise | `work-backlog` |
