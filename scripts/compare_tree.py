import json, os, subprocess

ROOT = r"C:\Users\wenji\Desktop\移动端应用开发\Homework1\2451316-CamCardReplica"

with open(os.path.join(os.environ["TEMP"], "remote_tree.json"), "r", encoding="utf-8") as f:
    remote = {k: v for k, v in json.load(f).items()}

out = subprocess.run(
    ["C:\\Program Files\\Git\\bin\\git.exe", "-C", ROOT, "ls-tree", "-r", "ed55ccb"],
    capture_output=True, text=True, encoding="utf-8",
).stdout

local = {}
for line in out.splitlines():
    parts = line.split("\t")
    if len(parts) != 2:
        print("skip:", repr(line)); continue
    meta, path = parts
    sha = meta.split(" ")[2]
    local[path] = sha

print("remote blobs:", len(remote), "local blobs:", len(local))
diffs = []
for k in remote:
    if k not in local:
        diffs.append("REMOTE_ONLY: " + k)
    elif local[k] != remote[k]:
        diffs.append("DIFF: " + k)
for k in local:
    if k not in remote:
        diffs.append("LOCAL_ONLY: " + k)
print("diff count:", len(diffs))
for d in diffs[:40]:
    print(d)
