"""gh.py: tiny GitHub REST helper for the Done. repo (no gh CLI on this PC).
Uses the credential git already stores for github.com; the token is never printed.
  python tools/gh.py create            -> create hamootax-ai/done-app (public) if missing
  python tools/gh.py runs              -> last 5 workflow runs
  python tools/gh.py wait [run_id]     -> poll the newest (or given) run until it finishes
  python tools/gh.py log <run_id>      -> print failed-step logs of a run
  python tools/gh.py release           -> latest release + assets
  python tools/gh.py artifact <run_id> <dir> -> download + unzip the screenshots artifact
"""
import io, subprocess, sys, time, zipfile
import certifi, requests

sys.stdout.reconfigure(encoding="utf-8")
OWNER, REPO = "hamootax-ai", "done-app"


def token():
    out = subprocess.run(["git", "credential", "fill"], input="protocol=https\nhost=github.com\n\n",
                         capture_output=True, text=True).stdout
    return dict(l.split("=", 1) for l in out.splitlines() if "=" in l)["password"]


H = {"Authorization": "Bearer " + token(), "Accept": "application/vnd.github+json", "User-Agent": "done-app-ci"}


def api(method, path, **kw):
    url = path if path.startswith("http") else "https://api.github.com" + path
    return requests.request(method, url, headers=H, verify=certifi.where(), timeout=120, **kw)


def create():
    r = api("GET", f"/repos/{OWNER}/{REPO}")
    if r.status_code == 200:
        print("exists:", r.json()["html_url"], "private=", r.json()["private"]); return
    r = api("POST", "/user/repos", json={"name": REPO, "private": False, "has_wiki": False,
                                          "description": "Done. - a personal iPhone reminder & alarm app (SwiftUI, AlarmKit). Code only; no user data."})
    print(r.status_code, r.json().get("html_url", r.text[:300]))


def runs(n=5):
    rs = api("GET", f"/repos/{OWNER}/{REPO}/actions/runs?per_page={n}").json().get("workflow_runs", [])
    for r in rs:
        print(r["id"], r["status"], r["conclusion"], r["head_sha"][:7], r["created_at"], r["html_url"])
    return rs


def wait(run_id=None):
    if not run_id:
        rs = runs(1)
        run_id = rs[0]["id"]
    while True:
        r = api("GET", f"/repos/{OWNER}/{REPO}/actions/runs/{run_id}").json()
        if r["status"] == "completed":
            print("RESULT", run_id, r["conclusion"], r["html_url"]); return r
        time.sleep(30)


def log(run_id):
    jobs = api("GET", f"/repos/{OWNER}/{REPO}/actions/runs/{run_id}/jobs").json()["jobs"]
    for j in jobs:
        bad = [s["name"] for s in j["steps"] if s["conclusion"] == "failure"]
        print("JOB", j["name"], j["conclusion"], "failed steps:", bad)
        if j["conclusion"] == "failure":
            txt = api("GET", f"/repos/{OWNER}/{REPO}/actions/jobs/{j['id']}/logs").text
            lines = txt.splitlines()
            errs = [l for l in lines if "error:" in l or "** BUILD FAILED" in l or "##[error]" in l]
            print("\n".join(errs[:60]) or "\n".join(lines[-80:]))


def artifact(run_id, dest, prefix="screenshots"):
    """Download + unzip the run's artifact whose name starts with prefix into dest."""
    for a in api("GET", f"/repos/{OWNER}/{REPO}/actions/runs/{run_id}/artifacts").json()["artifacts"]:
        if a["name"].startswith(prefix):
            z = zipfile.ZipFile(io.BytesIO(api("GET", a["archive_download_url"]).content))
            z.extractall(dest)
            print(*z.namelist(), sep=chr(10))


def release():
    r = api("GET", f"/repos/{OWNER}/{REPO}/releases/latest").json()
    print(r.get("html_url"))
    for a in r.get("assets", []):
        print(a["name"], a["size"], a["browser_download_url"])


if __name__ == "__main__":
    cmd, *a = sys.argv[1:]
    {"create": create, "runs": runs, "wait": wait, "log": log, "release": release, "artifact": artifact}[cmd](*a)
