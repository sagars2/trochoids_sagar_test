#!/usr/bin/env bash
# Runs in the dev containers. /in/head is the candidate, /in/base the reference.
# Usage: inside.sh ros1 | ros2 | speed
set -uo pipefail
out=$(mktemp -d)
set +u; source "/opt/ros/$ROS_DISTRO/setup.bash"; set -u

ros1() {
  cp -r /in/head /tmp/repo && cd /tmp/repo/ros1_ws || return 1
  catkin build --no-status -j2 && cd build/trochoids && ctest --output-on-failure
}

ros2() {
  cp -r /in/head /tmp/repo && cd /tmp/repo/ros2_ws || return 1
  colcon build --cmake-args -GNinja &&
    colcon test --return-code-on-test-failure --ctest-args --no-tests=error ||
    { colcon test-result --verbose; return 1; }
}

sanitize() {
  cd /in/head || return 1
  g++ -std=c++17 -O1 -g -w -fsanitize=address,undefined -fno-sanitize-recover=all \
    -Iinclude test/unit_test_trochoids.cpp src/*.cpp -lgtest -lpthread -o /tmp/san || return 1
  local pids=() rc=0
  for i in 0 1 2; do
    GTEST_TOTAL_SHARDS=3 GTEST_SHARD_INDEX=$i /tmp/san --gtest_brief=1 & pids+=($!)
  done
  for p in "${pids[@]}"; do wait "$p" || rc=1; done
  return $rc
}

# Diagnostics without line numbers, so moved code is not reported as new.
diagnostics() {
  cd "$1" || return 1
  {
    for f in src/*.cpp; do
      g++ -std=c++17 -fsyntax-only -Wall -Wextra -Wpedantic -Iinclude "$f" 2>&1 | grep -E 'warning:|error:'
    done
    cppcheck --quiet --std=c++17 --enable=warning,performance,portability \
      --template='{file}: {id}: {message}' -Iinclude src 2>&1
    ament_cpplint --linelength=120 --filters=-whitespace/newline include src 2>&1 | grep -E '\[[a-z_/+]+\] \[[0-9]\]'
    ament_lint_cmake . 2>&1 | grep -E '^\S+:[0-9]+:'
    ament_flake8 . 2>&1 | grep -E '^\S+:[0-9]+:'
  } | sed -E "s#$1/##g; s/:[0-9]+(:[0-9]+)?:/:/" | LC_ALL=C sort
}

lint() {
  diagnostics /in/base > "$out/base.lint" & diagnostics /in/head > "$out/head.lint"; wait
  LC_ALL=C comm -13 "$out/base.lint" "$out/head.lint" > "$out/new.lint"
  echo "diagnostics: base $(wc -l < "$out/base.lint"), head $(wc -l < "$out/head.lint"), new $(wc -l < "$out/new.lint")"
  cat "$out/new.lint"
  [ ! -s "$out/new.lint" ]
}

duplicate_rate() { (cd "$1" && lizard -Eduplicate -l cpp include src) | sed -nE 's/^Total duplicate rate: ([0-9.]+)%.*/\1/p'; }

duplication() {
  local b h
  b=$(duplicate_rate /in/base); h=$(duplicate_rate /in/head)
  echo "duplicate rate: base ${b:-?}%, head ${h:-?}%"
  [ -n "$b" ] && [ -n "$h" ] && awk "BEGIN{exit !($h <= $b + 0.1)}"
}

# Uses the project's own build, so changes to compiler flags are timed too.
# Commits from before the ROS-free build existed are compiled directly.
build_bench() {
  for t in base head; do
    (
      if env -u ROS_VERSION cmake -S "/in/$t" -B "/tmp/bench-$t" -GNinja; then
        cmake --build "/tmp/bench-$t" --target trochoids-benchmark &&
          cp "/tmp/bench-$t/trochoids-benchmark" "/out/bench-$t"
      elif [ "$t" = base ]; then
        cd /in/base && g++ -std=c++17 -O3 -w -Iinclude test/all_benchmarks.cpp src/*.cpp \
          -lbenchmark -lpthread -o /out/bench-base
      fi
    ) &
  done
  wait
  [ -x /out/bench-base ] && [ -x /out/bench-head ]
}

case $1 in
  ros1) names=(ros1) ;;
  ros2) names=(ros2 sanitize lint duplication build_bench) ;;
  speed) exec python3 /dev-tools/bench.py /out/bench-base /out/bench-head ;;
  *) echo "unknown phase: $1" >&2; exit 2 ;;
esac

pids=() failed=0
for n in "${names[@]}"; do "$n" > "$out/$n.log" 2>&1 & pids+=($!); done
for i in "${!names[@]}"; do
  if wait "${pids[$i]}"; then echo "PASS ${names[$i]}"; else
    echo "FAIL ${names[$i]}"; tail -n 40 "$out/${names[$i]}.log"; failed=1
  fi
done
grep -hE '^(diagnostics|duplicate rate):' "$out"/*.log
exit $failed
