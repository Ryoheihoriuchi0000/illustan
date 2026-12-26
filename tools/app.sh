#!/bin/bash
# Sends new pictures, new words under them and new colors to the app without an App Store update: tools/app.sh "message"
# The app takes them from roze/1 on the public site of all apps (a clone of ryoheihoriuchi0000.github.io next to this folder, or $PUBLIC).
# The pictures come from gh-pages, which only keeps the drawings now that the website is closed. Take the rest from the committed data, not from the working files.
set -e
cd "$(dirname "$0")/.."
P=${PUBLIC:-$(cd .. && pwd)/ryoheihoriuchi0000.github.io}
git -C "$P" pull -q --ff-only origin main
C=$(mktemp -d); W=$(mktemp -d); T=$(mktemp -d); git worktree add -q --detach "$C" HEAD
git fetch -q origin +gh-pages:refs/remotes/origin/gh-pages; git worktree add -q --detach "$W" origin/gh-pages
(cd "$C" && node ios/tools/data.js "$W" "$T" && OUT="$P/roze/1" node ios/tools/serve.js "$W" "$T/more.json")
git worktree remove --force "$C"; git worktree remove --force "$W"; rm -rf "$T"
cd "$P"; git add -A roze; git commit -qm "${1:-ロゼに出す絵と説明文を更新}

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01HeugrpJ9zqLZ9shESm8ogL" -- roze && git push -q origin HEAD:main && echo sent || echo nochange
