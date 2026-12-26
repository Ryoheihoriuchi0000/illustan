"""Prints the id of the simulator to use. Pro: the newest iPhone N Pro. small: the smallest phone there is. Duo: the folding one."""
import json, re, sys
want = {"Pro": [r"iPhone (\d+) Pro$"], "small": [r"iPhone SE.*?(\d*)\D*$", r"iPhone (\d+)e$", r"iPhone (\d+)$"], "Duo": [r"iPhone Duo()"]}[sys.argv[1]]
have = [(d["name"], k, d["udid"]) for k, v in json.load(sys.stdin)["devices"].items() if "iOS" in k for d in v]
# Buying in a test fails on the simulator of iOS 26.5 ("notEntitled": developer.apple.com/forums/thread/826971), so 26.2 is used where it is installed.
if sys.argv[1] != "Duo":
    have = [h for h in have if h[1].endswith("iOS-26-2")] or have
for w in want:
    hit = [(int(m[1] or 0), k, n, u) for n, k, u in have if (m := re.match(w, n))]
    if hit:
        print(max(hit)[2:], file=sys.stderr)
        print(max(hit)[3])
        break
else:
    sys.exit("no simulator for " + sys.argv[1])
