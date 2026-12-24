#!/bin/bash
# Build and push the site to gh-pages (one commit per publish, history kept).
set -e
cd "$(dirname "$0")/.."
# Build from the last commit, not from the working files: batches that are being redrawn right now stay out.
C=$(mktemp -d); git worktree add -q --detach "$C" HEAD
(cd "$C" && node tools/fit.js && CNAME=illustan.artemisapp.fyi node tools/build.js site)
rm -rf site; cp -a "$C/site" site; git worktree remove --force "$C"
W=$(mktemp -d); git fetch -q origin +gh-pages:refs/remotes/origin/gh-pages 2>/dev/null && git worktree add -q "$W" -B gh-pages origin/gh-pages || git worktree add -q --orphan -b gh-pages "$W"
find "$W" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp -a site/. "$W"/; cd "$W"; git add -A
git commit -qm "${1:-サイトを更新}

Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01HeugrpJ9zqLZ9shESm8ogL" || { echo nochange; }
git push -q -u origin gh-pages; cd - >/dev/null; git worktree remove --force "$W"; git branch -D gh-pages -q; echo published
