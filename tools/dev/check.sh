#!/usr/bin/env bash
# Quality gate: ROS 1 and ROS 2 builds, tests, sanitizers, lint, duplication, speed.
# Usage: tools/dev/check.sh [tree] [base-ref]
# Lint, duplication and speed are compared with base, so only regressions fail.
# SKIP_SPEED=1 leaves out the speed check, and then nothing is stamped.
# A clean, committed tree that passes is stamped; ship.sh refuses anything else.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tree=$(cd "${1:-$here/../..}" && git rev-parse --show-toplevel)
cd "$tree"
base=$(git rev-parse "${2:-$(git merge-base HEAD master)}^{commit}")
export COPYFILE_DISABLE=1

image() { # name, Dockerfile target
  docker image inspect "trochoids-dev:$1" >/dev/null 2>&1 ||
    docker build -t "trochoids-dev:$1" --target "$2" "$here"
}
image noetic ros1
image jazzy ros2

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/head" "$tmp/base" "$tmp/out"
before=$(git rev-parse 'HEAD^{tree}')
git ls-files -co --exclude-standard -z |
  while IFS= read -r -d '' f; do if [ -e "$f" ]; then printf '%s\0' "$f"; fi; done |
  tar --null -T - -cf - | tar -xf - -C "$tmp/head"
git archive "$base" | tar -xf - -C "$tmp/base"

run() { # image, cpus, phase
  docker run --rm --init --cpus "$2" -v "$tmp:/in:ro" -v "$tmp/out:/out" \
    -v "$here:/dev-tools:ro" "trochoids-dev:$1" bash /dev-tools/inside.sh "$3"
}
failed=0
run noetic 2 ros1 > "$tmp/ros1.log" 2>&1 & ros1=$!
run jazzy 5 ros2 || failed=1
wait "$ros1" || failed=1
cat "$tmp/ros1.log"
# Timed alone so the jobs above cannot skew it.
if [ -z "${SKIP_SPEED:-}" ] && [ -x "$tmp/out/bench-base" ] && [ -x "$tmp/out/bench-head" ]; then
  run jazzy 2 speed || failed=1
fi
[ "$failed" = 0 ] || exit 1
[ -z "${SKIP_SPEED:-}" ] || exit 0

if [ -z "$(git status --porcelain)" ] && [ "$(git rev-parse 'HEAD^{tree}')" = "$before" ]; then
  stamps=$(git rev-parse --path-format=absolute --git-common-dir)/dev-checks
  mkdir -p "$stamps"
  echo "$base" > "$stamps/$before"
  echo "STAMPED $before"
else
  echo "NOT STAMPED: commit everything, then rerun before shipping"
fi
