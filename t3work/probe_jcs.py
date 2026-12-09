import sys

sys.path.insert(0, r"D:\finaction-guard\src")
from finaction_guard.core.json_canonical import (  # noqa: E402
    StrictJSONError,
    canonical_text,
    loads_strict,
)

cases = [
    (1.0, "1"),
    (0.1, "0.1"),
    (0.002, "0.002"),
    (1e30, "1e+30"),
    (1e-27, "1e-27"),
    (-0.0, "0"),
    (333333333.33333329, "333333333.3333333"),
    (4.50, "4.5"),
    (1e21, "1e+21"),
    (1e-7, "1e-7"),
    (123456789012345680000.0, "123456789012345680000"),
]
bad = 0
for value, expected in cases:
    got = canonical_text(value)
    if got != expected:
        bad += 1
        print("MISMATCH", repr(value), "got", got, "expected", expected)
print("numbers ok" if bad == 0 else f"{bad} bad")

doc = {
    "numbers": [333333333.33333329, 1e30, 4.50, 2e-3, 1e-27],
    "string": "\u20ac$\u000f\nA'B\"\\\\\"/",
    "literals": [None, True, False],
}
print(canonical_text(doc))
print(repr(loads_strict('{"a":1,"b":[true,null]}')))
for bad_doc in ('{"a":1,"a":2}', '{"a": NaN}', "\ufeff{}"):
    try:
        loads_strict(bad_doc)
        print("NOT REJECTED", bad_doc)
    except StrictJSONError as exc:
        print("rejected:", exc)
