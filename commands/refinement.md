# Refinement Runbook

Canonical runbook for preparing and recording a backlog refinement. The
`refinement` skill on skill-aware tools (Claude, Codex) wraps this
runbook; Copilot and other prompt-first tools should follow these steps
directly.

Goal: turn a set of issue-tracker tickets into a single, decision-ready
refinement document — grouped, sized with story-point **proposals**, with
conflicts surfaced and a focused question list per ticket — and (after the
session) record the outcome. The issue tracker is read-only throughout — never
edit issues, transitions, or comments.

## Modes

This runbook has two modes. Ask the user which one at the start (default: infer
from whether a `docs/plans/refinement-<date>.md` already exists for today).

- **prep** (before the session) — fetch tickets, ground them in the code, and
  produce the question/decision document.
- **outcome** (after the session) — re-fetch the same tickets (they usually
  changed during refinement), diff against the prep doc, and rewrite it into a
  "decided / changed / still open" record.

## Safety

- **Never** mutate the issue tracker (no comments, transitions, edits,
  assignments, story points). Story points are **proposed in the doc only**; the
  user sets them in the tracker.
- **Never** run `git commit` — the user commits themselves.
- Story-point scale: small change = 1, 13+ = split. Proposals start the
  conversation, they are not final.
- Stop and ask when a ticket is ambiguous or empty; do not invent scope.

## Inputs

Ask the user at start (keep it to one question at a time):

1. Which tickets? A sprint name, an explicit key list, or "the next refinement".
2. Issue-tracker project key (`CONVENTIONS.md` § Tooling, else backlog
   filenames: the uppercase acronym in `docs/backlog/<KEY>-*.md`).
3. Mode (`prep` / `outcome`) — or let it infer from today's doc.

## Phase 0 — Tracker connection is mandatory

A live connection to the issue tracker is a **hard precondition**. Refining on
local docs alone produces estimates on stale information — do not do it. CLI
first:

1. The tracker **CLI** (`ankitpokhrel/jira-cli` for Jira — verify with
   `jira me`; recipes in `skills/service-cli/references/jira.md`).
2. The tracker's **connector** only when the CLI is not installed and cannot
   be installed now — say so in the recap.

If neither connects, **stop** and help the user get connected before continuing:

- Jira CLI: `brew install ankitpokhrel/jira-cli/jira-cli` then `jira init`.
- Connector: walk them through authenticating it in claude.ai.

Never silently fall back to local-only refinement.

## Phase 1 — Fetch tickets (read-only)

Via the connected method from Phase 0, fetch the batch in scope. With a CLI
(Jira example):

```bash
jira issue list --plain --no-truncate --jql 'project = KEY AND key in (KEY-1, ...)'
jira issue view KEY-XX --plain   # per-ticket: description, AC, links, parent
jira issue view KEY-XX --raw     # issue type, parent, Flagged, story points
```

The plain view leaves out the custom fields. The raw view is the API JSON:
issue type and parent sit under `.fields`, and Flagged and story points under
the custom-field ids the CLI config names (`issue.fields.custom`); a flagged
ticket carries `Impediment`. Read the description from the plain view, since
the raw one is ADF.

Without the CLI, query through the connector by the tracker's query language
(e.g. JQL `key in (KEY-1, KEY-2, ...)`) and request description, status, issue
type, parent, the Flagged field, and the story-point field.

Capture per ticket: key, summary, issue type, parent/epic, status, Flagged,
current story points (if any), full description + acceptance criteria, linked
issues, last-updated timestamp.

## Phase 2 — Ground each ticket in the codebase

For each ticket, before writing any question, check what already exists so
questions are specific and you don't ask about things already built:

1. Locate any local doc: `docs/backlog/<KEY>-*.md`, `docs/specs/`,
   `docs/plans/`. A `Blocked on: refinement — <question>` line under a BLI's
   status is a question the developer parked for this session.
2. Search the code for the surfaces the ticket touches (routes, collections,
   constants, components). Note what exists vs. what's new.
3. Flag, per ticket, whether a **DB migration** is expected (convention: every
   refined item states migration expectation).
4. Flag whether a **data-layer access-rule** change is implied (e.g. a Payload
   access rule).
5. When the ticket, an ADR or the client names a **reference implementation**
   (a proof of concept, a sandbox, an existing app), read it before probing
   any API: what it requests and shows points at what to measure. Verify its
   choices — a reference can send parameters the API ignores.
6. Run the files the ticket will touch past the `CONVENTIONS.md` rules that
   fire on touching a file (convert on touch, co-located tests). Their extra
   scope belongs in the story-point rationale.

## Phase 3 — Write the refinement document

Write to `docs/plans/refinement-<YYYY-MM-DD>.md`. Use this structure:

- **Header** — date, when prepped, how many tickets, SP-scale reminder, and the
  note that story points are proposals (not set in the tracker).
- **TL;DR — decide first** — the 2–4 blocking decisions that gate the rest
  (status models, rescoped/empty tickets, tightly-coupled groups).
- **Grouping** — group related tickets (usually by epic / shared surface) in
  tables: `Ticket | Title | What | SP proposal | Slices`. Note the dependency chain
  within a group and external dependencies outside the batch.
- **Slicing** — per ticket that trips a split trigger in `rules/mr-sizing.md`,
  the proposed slices in dependency order, one per reviewable MR, with the reason
  for each cut. Size is part of readiness: a ticket nobody can deliver in one
  reviewable MR is not ready, however clear its criteria are.
- **Conflicts (critical — resolve first)** — contradictions between tickets
  (enum mismatches, overlapping scope, fields referenced but not defined).
- **Questions per ticket** — a short, specific question list per ticket. Prefer
  questions that block sizing or implementation. Avoid questions answered by the
  code (Phase 2) or the acceptance criteria. The questions the developer parked
  in the ticket's BLI (Phase 2 step 1) go in its list, marked as coming from the
  developer. Above the questions, each story gets a **ready line** against
  `rules/ticket-flow.md` § Definition of Ready, leaving out the Size line:
  `**Ready:** ready` with nothing after it when the story fails no line, or
  `**Ready:** fails <line> (<what is missing>), …` naming only the lines it
  fails. The split into MRs is not one of those lines: a story whose slices are
  proposed under Slicing still reads `ready`. Bugs, tasks and support tickets
  get no ready line.
- **Cross-ticket questions** — migrations expected, access-rule changes, design
  coverage, "already refined / only needs sizing".
- **Local anchors** — the spec/BLI/code paths a reader should open.

## Phase 4 — Review pause (stop here, prep mode)

Print a summary: doc path, ticket count, number of blocking decisions, and the
biggest SP risks. Then stop. The document is the deliverable for the session —
do not edit the tracker or BLIs.

## Phase 5 — Outcome (after the session, outcome mode only)

Run only when the user returns after refinement:

1. Re-fetch the same tickets (Phase 1). They usually changed during the session.
2. Diff each ticket against the prep doc. Classify every prep question as:
   - **decided** — answered in the acceptance criteria now, or decided in
     session.
   - **changed** — ticket scope/parent/fields changed materially (call out
     rescoped or rewritten tickets explicitly — these usually need re-sizing).
   - **still open** — unresolved; carry forward as a blocker.
3. Rewrite the doc into an outcome record with sections: `TL;DR — status`,
   `Decided during refinement`, `Grouping (after refinement)` (with a "change vs
   <prep-date>" column), `Still open (before pickup)`, `Cross-ticket`, `Local
   anchors`.
4. Note where story points still need to be set in the tracker (the user does
   this).
5. For each decided question that came from a BLI's `Blocked on: refinement —`
   line, name the BLI and the line so the developer can remove it. Refinement
   does not edit the BLI (Phase 6 stays opt-in).

## Phase 6 — Optional BLI follow-up (after user ack)

Only on explicit request. For tickets that are now decided and ready, draft or
update the backlog item in `docs/backlog/` following `rules/backlog.md`
(PO-friendly acceptance criteria, field table for persisted fields, migration
expectation noted, `Related` links). Do not move or relocate BLIs — that is the
`close-sprint` flow's job.

## Output

End with a concise list of:

- The refinement doc path (written or rewritten)
- Ticket count and blocking-decision count
- Biggest SP risks / rescoped tickets
- Items still open that need a PO/user decision before pickup
- Last, one `Next step:` line, from the first row that applies:

  | Outcome | Next step |
  | --- | --- |
  | Prep doc written | the session, TL;DR decisions first (team with the PO) |
  | Items still open after the session | decide them before pickup (PO) |
  | Story points still to set | set them in the tracker (you) |
  | Every ticket decided and sized | `sprint-planning` |
