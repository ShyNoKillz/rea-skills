#!/usr/bin/env bash
# Claude Code and Codex update a plugin only when its version changes. Run on the staged sync:
# follow upstream's version, adding or raising +fork.N when content changes under the same one.
# Without an upstream version: start at 1.0.0 and raise the patch on each content change.
set -euo pipefail
dir="${1:-.}"
claude="$dir/.claude-plugin/plugin.json"; claude="${claude#./}"
codex=.codex-plugin/plugin.json

write() {
  for f in "$claude" "$codex"; do
    [ -f "$f" ] || continue
    # Rewrite only when needed, so an unchanged run leaves upstream's bytes alone.
    if [ "$(jq -r '.version // empty' "$f")" != "$1" ]; then
      jq --arg v "$1" '.version = $v' "$f" > "$f.tmp"; mv "$f.tmp" "$f"
    fi
    git add -f "$f"
  done
}

up=$(jq -r '.version // empty' "$claude")
old=$(git show "HEAD:$claude" | jq -r '.version // empty')

if [ -n "$up" ] && [ "${old%+fork.*}" != "$up" ]; then write "$up"; exit 0; fi
v="${old:-1.0.0}"
write "$v"
if [ -z "$old" ] || git diff --cached --quiet HEAD -- "$dir" ':!.github'; then exit 0; fi
if [ -n "$up" ]; then
  n=0; case "$old" in *+fork.*) n="${old##*+fork.}" ;; esac
  write "$up+fork.$((n + 1))"
else
  write "${old%.*}.$((${old##*.} + 1))"
fi
