#!/usr/bin/env bash
# Tests for test/push_preflight.sh, against a local bare repository standing in
# for GitHub and --depth 1 clones like the CI checkout.
#
#   test/push_preflight_test.sh
#
# Exits 0 when all cases pass, and 1 otherwise.
set -euo pipefail

SCRIPT="$(cd "$(dirname "$0")" && pwd)/push_preflight.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# independent of the user's git configuration (signing, hooks, default branch)
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.org
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.org

git init -q --bare -b master "$TMP/remote.git"
git clone -q "file://$TMP/remote.git" "$TMP/author" 2>/dev/null
git -C "$TMP/author" commit -q --allow-empty -m first
git -C "$TMP/author" push -q origin HEAD:master

failed=0

# check NAME EXPECTED_STATUS CLONE
check() {
  local name="$1" expected="$2" clone="$3" status=0 output before after
  before="$(git -C "$TMP/remote.git" rev-parse master)"
  output="$(cd "$clone" && "$SCRIPT" master 2>&1)" || status=$?
  after="$(git -C "$TMP/remote.git" rev-parse master)"
  if [ "$status" = "$expected" ] && [ "$before" = "$after" ]; then
    echo "✔ $name"
  else
    echo "✖ $name: exit $status, expected $expected; remote $before -> $after"
    echo "$output" | sed 's/^/    /'
    failed=1
  fi
}

git clone -q --depth 1 "file://$TMP/remote.git" "$TMP/current"
check "passes at the tip of the branch" 0 "$TMP/current"

git -C "$TMP/current" commit -q --allow-empty -m local
check "passes with a commit to push, without pushing it" 0 "$TMP/current"

git clone -q --depth 1 "file://$TMP/remote.git" "$TMP/behind"
git -C "$TMP/author" commit -q --allow-empty -m second
git -C "$TMP/author" push -q origin HEAD:master
check "fails when the remote branch has moved on" 1 "$TMP/behind"

git clone -q --depth 1 "file://$TMP/remote.git" "$TMP/denied"
git -C "$TMP/denied" config remote.origin.receivepack false
check "fails when the remote refuses a push" 1 "$TMP/denied"

exit "$failed"
