#!/bin/bash
# tools/accept.sh 500-02 500-03 : check, commit and publish finished batches
set -e; cd "$(dirname "$0")/.."; F=(); for b in "$@"; do F+=("data/$b.js"); done
node tools/check.js "${F[@]}" | grep -v look
git add tools "${F[@]}"; git commit -qm "$* ${MSG:-を追加}

Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01HeugrpJ9zqLZ9shESm8ogL"
set -o pipefail; tools/publish.sh "$* ${MSG:-を追加}" 2>&1 | grep -v remote; git push -q origin main 2>&1 | grep -E "rejected|error" || true
[ "$(git ls-remote origin refs/heads/main | cut -f1)" = "$(git rev-parse HEAD)" ] && echo pushed
