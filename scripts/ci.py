"""CI helper: status / fetch / metrics for this repo's GitHub Actions run.

All requests go to api.github.com with proxies explicitly disabled (the
machine has a local proxy that refuses api.github.com). The token is read
from the GH_TOKEN environment variable and is never printed.

Usage:
  python scripts/ci.py status
  python scripts/ci.py fetch [run_id]
  python scripts/ci.py metrics <report.json> [--baseline <report.json>] [--check]
  python scripts/ci.py metrics <report.json> --baseline <report.json> --check [--fail-on-c45]
"""

import json
import os
import sys
import tempfile
import urllib.request
import zipfile

REPO = "wenjialu727/2451316-CamCardReplica"
API = "https://api.github.com/repos/" + REPO
TOKEN = os.environ.get("GH_TOKEN", "")

# Acceptance gate for the peer-review revision (see TRAE续跑说明.md).
# Recall is only judged against the baseline report; there is no self-invented
# absolute floor (the old 0.886 was the real 0.8866 truncated into a threshold).
EXPECTED_C45_TURNS = 3


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    """Artifact downloads 302 to signed blob storage, which rejects the
    Authorization header. Handle the redirect manually instead."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def _open(req):
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    return opener.open(req, timeout=120)


def call(path):
    req = urllib.request.Request(API + path)
    req.add_header("Authorization", "Bearer " + TOKEN)
    req.add_header("Accept", "application/vnd.github+json")
    req.add_header("User-Agent", "ci-tool")
    with _open(req) as r:
        return json.loads(r.read() or b"{}")


def download(url, dest):
    req = urllib.request.Request(url)
    req.add_header("Authorization", "Bearer " + TOKEN)
    req.add_header("User-Agent", "ci-tool")
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), _NoRedirect())
    try:
        with opener.open(req, timeout=120) as r:
            data = r.read()
    except urllib.error.HTTPError as e:
        if e.code not in (301, 302, 303, 307, 308):
            raise
        loc = e.headers["Location"]
        pure = urllib.request.Request(loc)
        pure.add_header("User-Agent", "ci-tool")
        with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(pure, timeout=120) as r:
            data = r.read()
    with open(dest, "wb") as f:
        f.write(data)


def status():
    runs = call("/actions/runs?per_page=3")["workflow_runs"]
    for r in runs:
        print(f"{r['id']}  {r['head_sha'][:8]}  {r['status']:<12}{r['conclusion'] or ''}")
    latest = runs[0]
    if latest["status"] != "completed":
        print("--- steps of run", latest["id"])
        for job in call(f"/actions/runs/{latest['id']}/jobs")["jobs"]:
            for s in job["steps"]:
                print(f"  {s['status']:<12}{(s['conclusion'] or ''):<12}{s['name']}")


def fetch(run_id=None):
    if run_id is None:
        run_id = call("/actions/runs?per_page=1")["workflow_runs"][0]["id"]
    arts = call(f"/actions/runs/{run_id}/artifacts")["artifacts"]
    target = next((a for a in arts if a["name"] == "vision-evaluation"), None)
    if target is None:
        print("no vision-evaluation artifact for run", run_id)
        sys.exit(1)
    dest = os.path.join(tempfile.gettempdir(), f"ci-{run_id}")
    os.makedirs(dest, exist_ok=True)
    zp = os.path.join(dest, "vision-evaluation.zip")
    download(target["archive_download_url"], zp)
    with zipfile.ZipFile(zp) as z:
        z.extractall(dest)
    for name in sorted(os.listdir(dest)):
        if name.endswith(".json"):
            print(os.path.join(dest, name))


def metrics(path, baseline=None, check=False, fail_on_c45=False):
    with open(path, encoding="utf-8") as f:
        rep = json.load(f)
    s = rep["summary"]
    ex = s["extraction"]
    print(f"report      {rep.get('date')}")
    print(f"detection   {s['detectedCount']}/{s['totalCards']}  rate={s['detectionRate']:.4f}")
    print(f"avgLineConf {s['averageLineConfidence']:.4f}")
    print(f"recall(ocr) {s['overallFieldRecall']:.4f}   recall(extracted) {ex['overallFieldRecall']:.4f}"
          f"  ({ex['overallHit']}/{ex['overallExpected']})")
    print(f"flagged     {ex['cardsFlaggedForReview']}   corrections {ex['correctionCount']}")
    print(f"failures    {len(rep['failures'])}")

    c45 = next((c for c in rep["perCard"] if c["id"] == "C45"), None)
    ok = True
    if c45 is None:
        print("C45         missing from perCard")
        ok = False
    else:
        print(f"C45         detected={c45['detected']} turns={c45['appliedQuarterTurns']}"
              f" avg={c45['averageConfidence']:.4f}")
        print("C45 conf    " + ", ".join(f"{v:.4f}" for v in c45.get("orientationConfidences", [])))
        print("C45 ratios  " + ", ".join(f"{v:.4f}" for v in c45.get("orientationHorizontalRatios", [])))
        print("C45 chars   " + ", ".join(str(v) for v in c45.get("orientationCharacterCounts", [])))
        print("C45 fieldHits " + ", ".join(str(v) for v in c45.get("orientationFieldMatchCounts", [])))
        previews = c45.get("orientationTextPreviews", [])
        if previews:
            for index, preview in enumerate(previews):
                print(f"C45 preview[{index}] {preview}")
        else:
            print("C45 preview (missing)")
        text = c45.get("recognizedText", "")
        if isinstance(text, str):
            text = " | ".join(line.strip() for line in text.splitlines() if line.strip())
        print("C45 text    " + str(text)[:200])
        print("C45 fields  " + json.dumps(c45.get("extractionCard", {}), ensure_ascii=False))
        in_failures = any(f["id"] == "C45" for f in rep["failures"])
        print(f"C45 in failures: {in_failures}")
        print(f"C45 upscale={c45.get('recognitionUpscaleFactor', 1)}")
        print(f"C45 selected-confidence={c45['averageConfidence']:.4f}"
              " (>0.3 视为打破地板)")

    others = [c for c in rep["perCard"] if c["id"] != "C45"]
    distribution = {}
    for card in others:
        factor = card.get("recognitionUpscaleFactor", 1)
        distribution[factor] = distribution.get(factor, 0) + 1
    non_one = [c["id"] for c in others if c.get("recognitionUpscaleFactor", 1) != 1]
    print("upscale factors: "
          + " ".join(f"{k}x={v}" for k, v in sorted(distribution.items()))
          + "，非 1 的 id: " + json.dumps(non_one, ensure_ascii=False))

    if baseline:
        with open(baseline, encoding="utf-8") as f:
            base = json.load(f)
        base_turns = {c["id"]: c["appliedQuarterTurns"] for c in base["perCard"]}
        base_detected = {c["id"]: c["detected"] for c in base["perCard"]}
        changed = []
        for c in rep["perCard"]:
            if c["id"] == "C45":
                continue
            if base_turns.get(c["id"]) != c["appliedQuarterTurns"] or \
               base_detected.get(c["id"]) != c["detected"]:
                changed.append(f"{c['id']}: turns {base_turns.get(c['id'])}->{c['appliedQuarterTurns']}"
                               f", detected {base_detected.get(c['id'])}->{c['detected']}")
        print(f"regressions {len(changed)}")
        for line in changed:
            print("  " + line)

    if check:
        problems = []
        if c45 is not None:
            turns = c45["appliedQuarterTurns"]
            verdict = "达标" if turns == EXPECTED_C45_TURNS else "未达标"
            print(f"C45 TARGET   turns={turns} expected={EXPECTED_C45_TURNS} -> {verdict}")
            if turns != EXPECTED_C45_TURNS and fail_on_c45:
                problems.append(f"C45 turns={turns} expected={EXPECTED_C45_TURNS}")
            if any(f["id"] == "C45" for f in rep["failures"]) and fail_on_c45:
                problems.append("C45 still in failures")
            for key in ("orientationCharacterCounts", "orientationFieldMatchCounts",
                        "orientationTextPreviews"):
                if not c45.get(key):
                    problems.append(f"C45 {key} missing or empty")
        else:
            problems.append("C45 missing from perCard")

        if baseline:
            base_json = json.load(open(baseline, encoding="utf-8"))
            base_recall = base_json["summary"]["overallFieldRecall"]
            print(f"recall baseline ocr={base_recall:.4f}  delta={s['overallFieldRecall'] - base_recall:+.4f}")
            if s["overallFieldRecall"] < base_recall - 1e-9:
                problems.append(f"overallFieldRecall {s['overallFieldRecall']:.4f} < baseline {base_recall:.4f}")
            base_after = base_json["summary"]["extraction"]["overallFieldRecall"]
            print(f"recall baseline extracted={base_after:.4f}  delta={ex['overallFieldRecall'] - base_after:+.4f}")
            if ex["overallFieldRecall"] < base_after - 1e-9:
                problems.append("overallFieldRecallAfterExtraction "
                                f"{ex['overallFieldRecall']:.4f} < baseline {base_after:.4f}")
            base_turns = {c["id"]: c["appliedQuarterTurns"] for c in base_json["perCard"]}
            base_detected = {c["id"]: c["detected"] for c in base_json["perCard"]}
            for c in rep["perCard"]:
                if c["id"] == "C45":
                    continue
                if base_turns.get(c["id"]) != c["appliedQuarterTurns"]:
                    problems.append(f"{c['id']} turns changed {base_turns.get(c['id'])}->{c['appliedQuarterTurns']}")
                if base_detected.get(c["id"]) != c["detected"]:
                    problems.append(f"{c['id']} detected changed {base_detected.get(c['id'])}->{c['detected']}")
        else:
            print("recall: 无基线，仅报告实测")
        for p in problems:
            print("CHECK FAIL  " + p)
        print("CHECK " + ("PASS" if not problems else "FAIL"))
        sys.exit(0 if not problems else 1)


def log(run_id=None, pattern=None):
    if run_id is None:
        run_id = call("/actions/runs?per_page=1")["workflow_runs"][0]["id"]
    jobs = call(f"/actions/runs/{run_id}/jobs")["jobs"]
    if not jobs:
        print("no jobs for run", run_id)
        sys.exit(1)
    job_id = jobs[0]["id"]
    dest = os.path.join(tempfile.gettempdir(), f"ci-log-{run_id}.txt")
    download(f"{API}/actions/jobs/{job_id}/logs", dest)
    needles = ("error:", "Error:", "failed", "XCTAssert", "fatal", "FAIL")
    printed = 0
    with open(dest, encoding="utf-8", errors="replace") as f:
        for line in f:
            text = line.rstrip()
            if any(n in text for n in needles):
                print(text[-300:])
                printed += 1
                if printed >= 40:
                    break
    if printed == 0:
        print("no error lines; full log at", dest)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "status"
    if cmd == "status":
        status()
    elif cmd == "fetch":
        fetch(int(sys.argv[2]) if len(sys.argv) > 2 else None)
    elif cmd == "log":
        log(int(sys.argv[2]) if len(sys.argv) > 2 else None)
    elif cmd == "metrics":
        args = [a for a in sys.argv[2:] if not a.startswith("--")]
        baseline = sys.argv[sys.argv.index("--baseline") + 1] if "--baseline" in sys.argv else None
        metrics(args[0], baseline, "--check" in sys.argv, "--fail-on-c45" in sys.argv)
    else:
        print(__doc__)
        sys.exit(2)
