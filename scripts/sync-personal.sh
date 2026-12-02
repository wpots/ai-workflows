#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
profile="$root/profiles/personal"
target=""
dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --project) [[ $# -ge 2 ]] || exit 2; target="$2"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done
[[ -n "$target" && -d "$target" ]] || { echo "Existing --project directory required" >&2; exit 2; }
target="$(cd "$target" && pwd -P)"
[[ "$target" != "$root" && "$target" != "$root/"* ]] || exit 2
[[ -f "$target/CONVENTIONS.md" ]] || { echo "Project-owned CONVENTIONS.md required" >&2; exit 2; }
revision="$(git -C "$root" rev-parse HEAD)"
[[ -z "$(git -C "$root" status --porcelain -- profiles/personal rules scripts/sync-personal.sh)" ]] || { echo "Commit source changes before syncing" >&2; exit 2; }
paths=(AGENTS.md CLAUDE.md AI-WORKFLOWS.md)
sources=("$profile/AGENTS.md" "$profile/CLAUDE.md" "$profile/AI-WORKFLOWS.md")
while IFS= read -r rule; do
  [[ "$rule" =~ ^[a-z-]+\.md$ ]] || exit 2
  paths+=("rules/$rule")
  sources+=("$root/rules/$rule")
done < "$profile/rules.txt"
for i in "${!paths[@]}"; do
  [[ -f "${sources[$i]}" && ! -L "${sources[$i]}" ]] || exit 2
  dest="$target/${paths[$i]}"
  [[ ! -L "$dest" && ! -L "$(dirname "$dest")" ]] || exit 2
done
[[ ! -L "$target/.ai-workflows-personal-revision" ]] || exit 2
for i in "${!paths[@]}"; do
  dest="$target/${paths[$i]}"
  if [[ "$dry" == 1 ]]; then
    printf 'Would sync %s\n' "${paths[$i]}"
  else
    mkdir -p "$(dirname "$dest")"
    cp "${sources[$i]}" "$dest"
  fi
done
if [[ "$dry" == 0 ]]; then
  printf '%s\n' "$revision" > "$target/.ai-workflows-personal-revision"
fi
printf 'Personal profile source: %s\n' "$revision"
