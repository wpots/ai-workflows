// Tests for skills/compact-sprint/scripts/check-changelog-keys.mjs. Run: node --test scripts/test-compact-sprint-check-keys.mjs
import assert from "node:assert/strict";
import { test } from "node:test";

import { compare, MAX_BYTES, tableRowKeys } from "../skills/compact-sprint/scripts/check-changelog-keys.mjs";

const original = [
  "| Ticket | Wat | Bewijs | Status |",
  "| --- | --- | --- | --- |",
  "| ACME-29 | Header | `aaaaaaaa` | Done |",
  "| `ACME-291` | Footer | `bbbbbbbb` | Done |",
  "| ACME-264/265 | Testomgeving | `cccccccc` | Done |",
  "| Newsletter-copy CMS-beheerbaar (BLI ACME-XXX) | `dddddddd` |",
].join("\n");

test("table-row keys: plain, backticked and combined rows; ticketless rows are skipped", () => {
  assert.deepEqual([...tableRowKeys(original)], ["ACME-29", "ACME-291", "ACME-264"]);
});

test("a compact version that keeps every row key passes", () => {
  const compact = "| ACME-29 | x |\n| ACME-291 | x |\n| ACME-264/265 | x |";
  const result = compare(original, compact);
  assert.deepEqual(result.missingRows, []);
  assert.equal(result.overSize, false);
});

test("ACME-29 is not found in a file that only names ACME-291", () => {
  const compact = "| ACME-291 | x |\n| ACME-264/265 | x |";
  assert.deepEqual(compare(original, compact).missingRows, ["ACME-29"]);
});

test("a key mentioned only in prose is reported but is not a missing row", () => {
  const withProse = `${original}\n- ACME-77: scope beperkt tot de werkzoekende.`;
  const compact = "| ACME-29 | x |\n| ACME-291 | x |\n| ACME-264/265 | x |";
  const result = compare(withProse, compact);
  assert.deepEqual(result.missingRows, []);
  assert.deepEqual(result.missingMentioned, ["ACME-77"]);
});

test("a compact version over the template target is flagged", () => {
  const compact = `| ACME-29 | x |\n| ACME-291 | x |\n| ACME-264/265 | x |\n${"x".repeat(MAX_BYTES)}`;
  assert.equal(compare(original, compact).overSize, true);
});
