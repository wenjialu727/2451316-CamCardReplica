import json, os, sys
from PIL import Image

root = r"C:\Users\wenji\Desktop\移动端应用开发\Homework1\2451316-CamCardReplica"
cards_dir = os.path.join(root, "dataset", "cards")
gt = json.load(open(os.path.join(root, r"dataset\ground_truth.json"), encoding="utf-8"))["cards"]
spec = json.load(open(os.path.join(root, r"dataset\cards_spec.json"), encoding="utf-8"))

failures = []

# every GT id has a spec entry and a PNG file
gt_ids = [c["id"] for c in gt]
spec_ids = [c["id"] for c in spec]
if gt_ids != spec_ids:
    failures.append("GT/spec id mismatch")
if len(set(gt_ids)) != 46:
    failures.append("GT ids not unique")

for c in gt:
    p = os.path.join(cards_dir, c["id"] + ".png")
    if not os.path.exists(p):
        failures.append("missing png " + c["id"])
        continue
    with Image.open(p) as im:
        w, h = im.size
    layout = next((s["layout"] for s in spec if s["id"] == c["id"]), "horizontal")
    expected = (720, 440) if layout == "horizontal" else (440, 720)
    if (w, h) != expected:
        failures.append(f"{c['id']} size {w}x{h} != {expected}")

# category coverage check
from collections import Counter
cat = Counter(s["category"] for s in spec)
print("category coverage:", dict(cat))
assert set(cat) == {"chinese", "english", "bilingual", "vertical", "multi-phone", "missing-field", "low-quality", "complex-background", "detection"}, cat

print("FAILURES:", failures if failures else "none")
sys.exit(1 if failures else 0)
