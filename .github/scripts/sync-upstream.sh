#!/usr/bin/env bash
# Replace this fork's files with upstream's latest, keep our sync files, re-apply any fix, validate, push.
set -euo pipefail
upstream="$1"

git fetch -q --depth 1 "https://github.com/$upstream.git" HEAD
sha=$(git rev-parse --short FETCH_HEAD)
git read-tree -u --reset FETCH_HEAD
# Upstream's workflows are left out: they should not run here, and the Actions token may not push them.
git rm -rqf --ignore-unmatch .github/workflows
git checkout -q HEAD -- .github/workflows/sync-upstream.yml .github/scripts

if [ -f .github/scripts/make-rea-plugin-claude-ai-compatible.sh ]; then
  bash .github/scripts/make-rea-plugin-claude-ai-compatible.sh
  git add -f plugins/rea
fi
git add -u
git add .claude-plugin
bash .github/scripts/set-version.sh plugins/rea

npx -y @anthropic-ai/claude-code@latest plugin validate .

if git diff --cached --quiet; then
  echo "Already up to date with $upstream@$sha"
  exit 0
fi
git commit -qm "Sync $upstream@$sha"
git push -q origin HEAD
echo "Synced $upstream@$sha"
