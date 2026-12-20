"""Print the UDID of an available iPhone simulator on the newest iOS runtime.

    python3 scripts/pick_simulator.py             # any iPhone
    python3 scripts/pick_simulator.py "Pro Max"   # the largest one, for App Store screenshots
"""
import json
import re
import subprocess
import sys

want = sys.argv[1] if len(sys.argv) > 1 else ""
data = json.loads(subprocess.run(["xcrun", "simctl", "list", "devices", "available", "-j"],
                                 capture_output=True, text=True, check=True).stdout)["devices"]


def version(runtime):
    return tuple(int(x) for x in re.findall(r"\d+", runtime.split("iOS")[-1]))


found = [(version(rt), d["name"], d["udid"]) for rt, devs in data.items() if "iOS" in rt
         for d in devs if d["name"].startswith("iPhone") and want in d["name"]]
if not found:
    sys.exit(f"no iPhone simulator matching {want!r}")
found.sort()
print(found[-1][2])
print(f"using {found[-1][1]}, iOS {'.'.join(map(str, found[-1][0]))}", file=sys.stderr)
