import base64, json, os, subprocess, sys, time, urllib.request, urllib.error
from pathlib import Path

REPO = "wenjialu727/2451316-CamCardReplica"
ROOT = Path(__file__).resolve().parents[1]
TOKEN = os.environ["GH_TOKEN"]
API = "https://api.github.com/repos/" + REPO
DEFAULT_REF = "main"

def parse_ref(argv):
    ref = DEFAULT_REF
    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg == "--ref":
            if i + 1 >= len(argv):
                sys.exit("--ref requires a branch name")
            ref = argv[i + 1]
            i += 2
        elif arg.startswith("--ref="):
            ref = arg.split("=", 1)[1]
            i += 1
        else:
            sys.exit("unknown argument: " + arg)
    if not ref:
        sys.exit("--ref must not be empty")
    return ref

REF = parse_ref(sys.argv[1:])

def req(method, url, body=None, tries=3):
    data = json.dumps(body).encode() if body is not None else None
    for i in range(tries):
        try:
            r = urllib.request.Request(url, data=data, method=method)
            r.add_header("Authorization", "Bearer " + TOKEN)
            r.add_header("Accept", "application/vnd.github+json")
            r.add_header("User-Agent", "doubao-agent")
            with urllib.request.urlopen(r, timeout=60) as resp:
                raw = resp.read()
                return resp.status, json.loads(raw) if raw else None
        except urllib.error.HTTPError as e:
            body = e.read().decode("utf-8", "replace")[:500]
            if i == tries - 1:
                print("HTTP", e.code, body)
                return e.code, None
            time.sleep(2 * (i + 1))
        except Exception:
            if i == tries - 1:
                raise
            time.sleep(2 * (i + 1))
    raise RuntimeError("unreachable")

GIT = r"C:\Program Files\Git\bin\git.exe"

def git(args):
    return subprocess.run([GIT, "-C", str(ROOT)] + args, capture_output=True, check=True)

def has_commits():
    st, _ = req("GET", API + "/commits?per_page=1")
    return st == 200

def branch_sha(ref):
    st, res = req("GET", API + "/git/ref/heads/" + ref)
    return (res or {}).get("object", {}).get("sha") if st == 200 else None

# GitHub Git Data API refuses blobs on a totally empty repo (409).
# Seed an initial commit via the Contents API (README) first.
seed_sha = None
if not has_commits():
    readme = git(["show", "HEAD:README.md"]).stdout
    payload = {"message": "chore: seed repository", "content": base64.b64encode(readme).decode()}
    st, res = req("PUT", API + "/contents/README.md", payload)
    print("seed:", st, (res or {}).get("commit", {}).get("sha") if res else None)
    if st != 201:
        sys.exit(1)
    seed_sha = res["commit"]["sha"]
elif branch_sha(REF) is not None:
    seed_sha = branch_sha(REF)
    print("parent (current %s):" % REF, seed_sha)
else:
    seed_sha = branch_sha(DEFAULT_REF)
    print("branch %s not found; branching from %s: %s" % (REF, DEFAULT_REF, seed_sha))

def commit_tree(sha):
    st, res = req("GET", API + "/git/commits/" + sha)
    return (res or {}).get("tree", {}).get("sha") if st == 200 else None

# No-op guard: the tree we would push is exactly local HEAD's tree.
# If the target branch tip already has it, skip without creating a commit or ref.
local_tree = git(["rev-parse", "HEAD^{tree}"]).stdout.decode("utf-8").strip()
tip_tree = commit_tree(seed_sha) if seed_sha else None
if tip_tree and tip_tree == local_tree:
    print("tree unchanged, skip")
    sys.exit(0)

paths = git(["ls-files", "-z"]).stdout.decode("utf-8").split("\0")
paths = [p for p in paths if p]
print("files:", len(paths))

tree = []
for i, p in enumerate(paths):
    blob = git(["show", "HEAD:" + p]).stdout
    payload = {"content": base64.b64encode(blob).decode(), "encoding": "base64"}
    st, res = req("POST", API + "/git/blobs", payload)
    if st != 201:
        print("blob fail", p, st); sys.exit(1)
    tree.append({"path": p, "mode": "100644", "type": "blob", "sha": res["sha"]})
    if (i + 1) % 10 == 0:
        print("blobs", i + 1, "/", len(paths))

st, tres = req("POST", API + "/git/trees", {"tree": tree})
print("tree:", st, tres.get("sha") if tres else None)
if st != 201:
    sys.exit(1)

msg = git(["log", "-1", "--format=%B"]).stdout.decode("utf-8").strip()
author = git(["config", "user.name"]).stdout.decode().strip()
email = git(["config", "user.email"]).stdout.decode().strip()
now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
commit = {"message": msg, "tree": tres["sha"], "parents": [seed_sha] if seed_sha else [],
          "author": {"name": author, "email": email, "date": now},
          "committer": {"name": author, "email": email, "date": now}}
st, cres = req("POST", API + "/git/commits", commit)
print("commit:", st, cres.get("sha") if cres else None)
if st != 201:
    sys.exit(1)
sha = cres["sha"]

st, rres = req("POST", API + "/git/refs", {"ref": "refs/heads/" + REF, "sha": sha})
if st == 201:
    print("ref created ok")
else:
    st2, _ = req("PATCH", API + "/git/refs/heads/" + REF, {"sha": sha, "force": True})
    print("ref updated:", st2)

st, br = req("GET", API + "/branches/" + REF)
print("verify branch:", (br or {}).get("name"), ((br or {}).get("commit") or {}).get("sha"))
