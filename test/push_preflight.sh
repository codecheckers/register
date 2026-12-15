#!/usr/bin/env bash
# Fail before a long render when its result could not be pushed: the checkout is
# behind the remote branch, or the remote refuses a push from here. A dry run
# only, nothing is pushed. It cannot foresee a commit that arrives later, during
# the render (see the concurrency group in .github/workflows/render.yml).
#
#   test/push_preflight.sh BRANCH
#
#   BRANCH    the branch on origin that the render will push to
#
# Run inside the checkout. Exits 0 when a push would be accepted, and 1 otherwise.
set -euo pipefail

BRANCH="${1:?usage: push_preflight.sh BRANCH}"

if git push --dry-run origin "HEAD:refs/heads/$BRANCH"; then
  echo "✔ a push to $BRANCH would be accepted"
else
  echo "::error::A push to $BRANCH would fail (see git's message above), not starting the render"
  exit 1
fi
