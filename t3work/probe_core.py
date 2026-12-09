import subprocess

state = ["0"] + [""] * 10
event = ["1", "1", "i1", "h1", "", "", "", "", "", "", "", ""]
record = "\t".join(state + event)
print("fields:", len(record.split("\t")))
proc = subprocess.run(
    ["/usr/local/bin/core_check"], input=record + "\n", text=True, capture_output=True
)
print("rc:", proc.returncode)
print("stdout:", repr(proc.stdout))
print("stderr:", repr(proc.stderr))
