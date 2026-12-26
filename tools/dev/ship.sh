#!/usr/bin/env bash
# Push a checked branch and open a PR. Never pushes master, never forces.
# Usage: tools/dev/ship.sh <tree> <pr-title> <pr-body-file>
set -euo pipefail
die() { echo "REFUSED: $*" >&2; exit 1; }
[ $# -eq 3 ] || die "usage: ship.sh <tree> <pr-title> <pr-body-file>"
body=$(cd "$(dirname "$3")" && pwd)/$(basename "$3")
[ -s "$body" ] || die "empty PR body"
cd "$1"
branch=$(git symbolic-ref --quiet --short HEAD) || die "detached HEAD"
[[ $branch == improve/* ]] || die "branch must be improve/*, got $branch"
[ -z "$(git status --porcelain)" ] || die "uncommitted changes"
stamp=$(git rev-parse --path-format=absolute --git-common-dir)/dev-checks/$(git rev-parse 'HEAD^{tree}')
[ -f "$stamp" ] || die "this exact tree has not passed check.sh"
[ "$(cat "$stamp")" = "$(git merge-base HEAD master)" ] || die "checked against a different base"

git push -u origin "HEAD:refs/heads/$branch"
repo=$(git remote get-url origin | sed -E 's#^(git@github.com:|https://github.com/)##; s#\.git$##')
if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
  # Explicit repo: gh could otherwise target an upstream repository.
  gh pr create --repo "$repo" --base master --head "$branch" --title "$2" --body-file "$body"
else
  echo "Pushed. gh is not logged in; open the PR at https://github.com/$repo/compare/master...$branch?expand=1"
fi
