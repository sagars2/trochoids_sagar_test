"""Fail if any fixed-input benchmark is reproducibly slower than base."""
import json
import re
import subprocess
import sys

LIMIT = 1.10


def best_times(binaries, pattern, rounds, min_time):
    """Return the fastest CPU time per benchmark, alternating the binaries."""
    best = [{}, {}]
    for r in range(rounds):
        for i in (0, 1) if r % 2 else (1, 0):
            raw = subprocess.run(
                [binaries[i], f'--benchmark_filter={pattern}',
                 f'--benchmark_min_time={min_time}s', '--benchmark_format=json'],
                check=True, capture_output=True, text=True).stdout
            for b in json.loads(raw)['benchmarks']:
                t = b['cpu_time'] * {'ns': 1, 'us': 1e3, 'ms': 1e6}[b['time_unit']]
                best[i][b['name']] = min(t, best[i].get(b['name'], t))
    return best


def ratios(best):
    base, head = best
    return {n: head[n] / base[n] for n in base if n in head}


binaries = sys.argv[1:3]
# Random-input benchmarks use random_device, so runs are not comparable.
first = best_times(binaries, '-[Rr]andom', 5, 0.02)
result = ratios(first)
if not result:
    sys.exit('FAIL speed: no common benchmarks')
removed = first[0].keys() - first[1].keys()
slow = [n for n, r in result.items() if r > LIMIT]
if slow:
    pattern = '^(' + '|'.join(map(re.escape, slow)) + ')$'
    result.update(ratios(best_times(binaries, pattern, 9, 0.05)))
    slow = [n for n in slow if result[n] > LIMIT]
for name, r in sorted(result.items(), key=lambda x: x[1]):
    if abs(r - 1) > 0.05:
        print(f'  {name}: {r:.2f}x base time')
if removed:
    print('  removed benchmarks:', ', '.join(sorted(removed)))
verdict = 'FAIL' if slow or removed else 'PASS'
print(f'{verdict} speed ({len(result)} benchmarks, limit {LIMIT:.2f}x)')
sys.exit(bool(slow or removed))
