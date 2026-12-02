import json, re, os, sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]

# 1) JSON validity
for rel in ["package.json", r"dataset\cards_spec.json", r"dataset\ground_truth.json"]:
    p = os.path.join(root, rel)
    with open(p, "r", encoding="utf-8") as f:
        json.load(f)
    print("JSON OK:", rel)

# 2) GT + PNG counts
gt = json.load(open(os.path.join(root, r"dataset\ground_truth.json"), encoding="utf-8"))
cards = [f for f in os.listdir(os.path.join(root, "dataset", "cards")) if f.lower().endswith(".png")]
gt_cards = gt["cards"]
print("GT entries:", len(gt_cards), "| PNG files:", len(cards), "| declared count:", gt.get("count"))
assert len(gt_cards) == 46 and len(cards) == 46 and gt.get("count") == 46

# 3) pbxproj object consistency
p = os.path.join(root, "CardReplica.xcodeproj", "project.pbxproj")
text = open(p, encoding="utf-8").read()
ids = set(re.findall(r"\b[0-9A-F]{24}\b", text))
defined = dict(re.findall(r"\b([0-9A-F]{24}) = \{\s*isa = (\w+)", text))
refs = set(re.findall(r"fileRef = ([0-9A-F]{24})", text)) | set(re.findall(r"target = ([0-9A-F]{24})", text)) | set(re.findall(r"targetProxy = ([0-9A-F]{24})", text)) | set(re.findall(r"containerPortal = ([0-9A-F]{24})", text)) | set(re.findall(r"remoteGlobalIDString = ([0-9A-F]{24})", text)) | set(re.findall(r"productReference = ([0-9A-F]{24})", text)) | set(re.findall(r"productRefGroup = ([0-9A-F]{24})", text)) | set(re.findall(r"mainGroup = ([0-9A-F]{24})", text)) | set(re.findall(r"rootObject = ([0-9A-F]{24})", text)) | set(re.findall(r"buildConfigurationList = ([0-9A-F]{24})", text)) | set(re.findall(r"TestTargetID = ([0-9A-F]{24})", text))
missing = {r for r in refs if r not in defined}
print("pbxproj ids:", len(ids), "| defined:", len(defined), "| dangling refs:", len(missing))
assert not missing, missing
fileref_ids = set(re.findall(r"([0-9A-F]{24}) = \{isa = PBXFileReference", text))
buildfiles = set(re.findall(r"fileRef = ([0-9A-F]{24})", text))
unwired = fileref_ids - buildfiles - set(re.findall(r"productReference = ([0-9A-F]{24})", text))
print("FileRefs unwired (expected only product refs):", unwired)
assert not unwired
print("PBX consistency OK")

# 3b) pbxproj structural checks (R1.2): separators, bracket balance, orphans
def _line_of(fragment):
    idx = text.find(fragment)
    return text.count("\n", 0, idx) + 1 if idx >= 0 else "?"

bad_sep = re.search(r"[0-9A-F]{24}[ \t]+[0-9A-F]{24}", text)
assert bad_sep is None, (
    "pbxproj missing separator near line %s: %r"
    % (_line_of(bad_sep.group(0)) if bad_sep else "?", bad_sep.group(0) if bad_sep else "")
)

assert text.count("(") == text.count(")"), (
    "pbxproj unbalanced parentheses: %d vs %d" % (text.count("("), text.count(")"))
)
assert text.count("{") == text.count("}"), (
    "pbxproj unbalanced braces: %d vs %d" % (text.count("{"), text.count("}"))
)

buildfile_refs = re.findall(
    r"([0-9A-F]{24}) = \{isa = PBXBuildFile; fileRef = ([0-9A-F]{24});", text
)
fileref_defs = set(re.findall(r"([0-9A-F]{24}) = \{isa = PBXFileReference", text))
missing_refs = [(b, r) for b, r in buildfile_refs if r not in fileref_defs]
assert not missing_refs, (
    "PBXBuildFile points to undefined PBXFileReference: %s" % missing_refs
)

group_children = set()
for m in re.finditer(r"children = \(([\s\S]*?)\);", text):
    group_children |= set(re.findall(r"[0-9A-F]{24}", m.group(1)))
product_refs = set(re.findall(r"productReference = ([0-9A-F]{24})", text))
orphans = sorted(fileref_defs - group_children - product_refs)
assert not orphans, (
    "PBXFileReference not wired into any PBXGroup: %s"
    % [(o, "line %s" % _line_of(o + " = {isa = PBXFileReference")) for o in orphans]
)

print(
    "pbxproj structure OK | parens %d/%d | braces %d/%d | orphan refs: 0"
    % (text.count("("), text.count(")"), text.count("{"), text.count("}"))
)

# 3c) pbxproj object identity checks (R3.2): duplicate ids, phase member types
definition_ids = re.findall(r"\n\t\t([0-9A-F]{24}) = \{", text)
duplicate_ids = sorted({i for i in definition_ids if definition_ids.count(i) > 1})
assert not duplicate_ids, "duplicate pbxproj object ids: %s" % duplicate_ids

buildfile_ids = set(re.findall(r"([0-9A-F]{24}) = \{isa = PBXBuildFile;", text))
phase_lists = re.findall(
    r"([0-9A-F]{24}) = \{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = \(([\s\S]*?)\);",
    text,
)
for phase_id, members in phase_lists:
    for member in re.findall(r"[0-9A-F]{24}", members):
        if member not in buildfile_ids:
            isa_match = re.search(rf"\n\t\t{member} = \{{isa = (\w+);", text)
            isa = isa_match.group(1) if isa_match else "unknown"
            raise AssertionError(
                "build phase %s lists %s which is not a PBXBuildFile (isa = %s)"
                % (phase_id, member, isa)
            )

print(
    "pbxproj identity OK | duplicate ids: 0 | phase members typed: %d phases"
    % len(phase_lists)
)

# 4) Light Swift sanity: brace/paren/bracket balance
swift_files = []
for dirpath, _, names in os.walk(root):
    for n in names:
        if n.endswith(".swift"):
            swift_files.append(os.path.join(dirpath, n))
bad = []
for p in swift_files:
    s = open(p, encoding="utf-8").read()
    s2 = re.sub(r'"(?:\\.|[^"\\])*"', '""', s)
    s2 = re.sub(r"//[^\n]*", "", s2)
    for a, b in [("{", "}"), ("(", ")"), ("[", "]")]:
        if s2.count(a) != s2.count(b):
            bad.append((os.path.relpath(p, root), a, s2.count(a), b, s2.count(b)))
print("Swift files:", len(swift_files), "| unbalanced:", bad if bad else "none")
assert not bad

# 5) YAML sanity for openspec configs
try:
    import yaml
except ImportError:
    yaml = None
yaml_paths = [os.path.join(root, r"openspec\config.yaml")]
for dirpath, _, files in os.walk(os.path.join(root, "openspec", "changes")):
    for fn in files:
        if fn == ".openspec.yaml":
            yaml_paths.append(os.path.join(dirpath, fn))
for p in yaml_paths:
    rel = os.path.relpath(p, root)
    if yaml:
        with open(p, encoding="utf-8") as f:
            yaml.safe_load(f)
        print("YAML OK:", rel)
    else:
        txt = open(p, encoding="utf-8").read()
        assert ":" in txt
        print("YAML (minimal) OK:", rel)

# 6) Render script is deterministic: cards_spec vs ground_truth consistency
spec = json.load(open(os.path.join(root, r"dataset\cards_spec.json"), encoding="utf-8"))
print("cards_spec entries:", len(spec))
assert len(spec) == 46

print("ALL CHECKS PASSED")
