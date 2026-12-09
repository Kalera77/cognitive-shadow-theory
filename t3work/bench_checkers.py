import subprocess
import time

trace = open("/tmp/canonical_trace.tsv", encoding="utf-8").read()
state = ["0"] + [""] * 10
event = ["1", "1", "i1", "h1", "", "", "", "", "", "", "", ""]
core_record = "\t".join(state + event) + "\n"

for name, command, data in (
    ("trace_check", "/usr/local/bin/trace_check", trace),
    ("core_check", "/usr/local/bin/core_check", core_record),
):
    warm = subprocess.run([command], input=data, text=True, capture_output=True)
    assert warm.returncode == 0, (name, warm.returncode, warm.stderr)
    count = 100
    started = time.perf_counter()
    for _ in range(count):
        run = subprocess.run([command], input=data, text=True, capture_output=True)
        assert run.returncode == 0, (name, run.returncode, run.stderr)
    per_call = (time.perf_counter() - started) / count * 1000.0
    print(f"{name}: {per_call:.2f} ms/call (n={count})")
