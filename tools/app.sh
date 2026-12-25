#!/bin/bash
# Sends new pictures, new words under them and new colors to the app without an App Store update: tools/app.sh "message"
# The pages of the site stay as they are; only app/1 on gh-pages changes. Take it from the committed data, not from the working files.
set -e
cd "$(dirname "$0")/.."
C=$(mktemp -d); W=$(mktemp -d); T=$(mktemp -d); git worktree add -q --detach "$C" HEAD
git fetch -q origin +gh-pages:refs/remotes/origin/gh-pages; git worktree add -q --detach "$W" origin/gh-pages
(cd "$C" && node ios/tools/data.js "$W" "$T" && node ios/tools/serve.js "$W" "$T/more.json")
cd "$W"; git add -A app; git commit -qm "${1:-アプリに出す絵と説明文を更新}

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01HeugrpJ9zqLZ9shESm8ogL" && git push -q origin HEAD:gh-pages && echo sent || echo nochange
cd - >/dev/null; git worktree remove --force "$C"; git worktree remove --force "$W"; rm -rf "$T"
