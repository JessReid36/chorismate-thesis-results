#!/usr/bin/env python3
"""
a4r.py - SP_AMENDMENT4.txt A4.6 on hpc1: the re-run of the three frames whose B_sp chain had a machinery stop (A4.1:
f20000_r8_a1 job_ts, f36665_r8_a1 job_ts_freq_irc, f50892_r8_a1 job_r_irc). Python 3.6, standard library, plus
qstat, qsub, df, du and python3 on hpc1. Run from anywhere; it works in ~/system_development.

  python3 a4r.py p1
      A4.6 steps 1-4. Step 1 checks and writes nothing. Steps 2-4 then:
        - report each stopped job's times and nodes;
        - write LEFT_QUEUE.txt in the three run folders;
        - put the amended spa_package.py in place (the committed one kept as superseded_a4/);
        - run the old-against-new test and reader run 2;
        - generate the three run folders again into staging/a4r_20261201/gen and compare.
      Writes package_reports/r2_20261201/. Renames nothing and submits nothing.
  python3 a4r.py p1b
      Resumes p1 after it stopped in step 4 on GENERATOR_LOG.txt's run-list line (1 December, 19:36 run;
      SP_AMENDMENT4_ERRATUM1.txt). It checks that steps 1-3 left what they should: the reader in place, LEFT_QUEUE.txt
      as written, and reader run 2's files in package_reports/r2_20261201/, re-compared from those files. It then
      repeats step 1's queue, folder and disk checks, compares the existing generation as gen_compare() does, and
      writes the record. Renames nothing and submits nothing.
  python3 a4r.py p2
      A4.6 steps 5-6, once p1's output has been committed. It repeats every check, then:
        - renames the stopped jobs' step folders with _stop1;
        - copies in fresh step folders from the generation;
        - fills each run folder's a4_rerun/ and moves SUBMITTED aside;
        - submits the 13 jobs.
      Writes package_waves/a4_rerun_20261201/.

Every check that fails stops the program (exit 1) with STOP and the reason. A stop before a step leaves that step and
every later one undone. Nothing outside the three run folders, superseded_a4/, the staging folder and the two output
folders is written. No file an ORCA job wrote is changed or deleted: step folders are only renamed. Written for
SP_AMENDMENT4.txt (results 2affe50) and its erratum; code tier1-realism edc3003.
"""
import datetime, glob, hashlib, os, re, shutil, subprocess, sys

ROOT = os.environ.get("A4R_ROOT", "/home/18660916/system_development")      # A4R_* only for the rehearsal off hpc1
SDR = "05_qmmm/24_sp_barriers"
BANDSR = "05_qmmm/23_c4_reactant/c4_bands.tsv"
SD = os.path.join(ROOT, SDR)
ST = os.path.join(SD, "staging", "a4r_20261201")
GEN = os.path.join(ST, "gen")
OUTR = SDR + "/package_reports/r2_20261201"
OUT = os.path.join(ROOT, OUTR)
OUT2 = os.path.join(SD, "package_waves", "a4_rerun_20261201")
SUP = os.path.join(SD, "superseded_a4")
USER = "18660916"
GB = 1000000                                     # KiB, as the job scripts count a GB (df -Pk Available >= N * 1000000)
NEED_KB = int(os.environ.get("A4R_NEED_KB", 3 * 11 * GB + 20 * GB))    # A2.10 / A4.6 step 1: 3 x 11 GB + 20 GB
DOC_QUOTA_KB = 10 ** 12 // 1024                  # hpc1's documented 1 TB quota (as pkg_waves.py measures it)

OLD = "64d1efb6a8d2ce13f270670c713e70c77a8d4f66f1baad360847009d3392afb9"   # spa_package.py, SP_AMENDMENT2.txt
NEW = "498a2142fbd077be988a749a70224dbb8518ce73929e3d84cdd27d5f00b5b132"   # spa_package.py, SP_AMENDMENT4.txt A4.5
SRC = {"spa_package_stats.py": "dcd2bced2d91b39bad75006826e45f97af8e38b152a99223e52966d4e9e64fbd",
       "spa_report.py": "c1e376625d17943f5fec546803d9865047a234aabbf1073d9fafb4a1d95b0782",
       "spa_stage.py": "eedf52fd15db6847a6c56d335a528e92cf9e75f907f029b1e6a60537b4506181",
       "spa_prepare.py": "66c9f4a4e3544e58e866baeb33afa7e9717711f124a249a5ee3ef737a64cec8f"}
BANDS_SHA = "f5c5d2da15a9145ba364ef187ef077aedfc9e47c2189cdaf8662470dde756d34"

JOBS = ["job_ts", "job_ts_freq_irc", "job_r_irc", "job_r_irc_freq", "job_p_irc", "job_p_irc_freq", "job_r0", "job_r0_freq"]
STEPS = {"job_ts": ["ts"], "job_ts_freq_irc": ["ts_freq", "irc"], "job_r_irc": ["r_irc"], "job_r_irc_freq": ["r_irc_freq"],
         "job_p_irc": ["p_irc"], "job_p_irc_freq": ["p_irc_freq"], "job_r0": ["r0"], "job_r0_freq": ["r0_freq"]}
DEP = {"job_ts": None, "job_ts_freq_irc": "job_ts", "job_r_irc": "job_ts_freq_irc", "job_r_irc_freq": "job_r_irc",
       "job_p_irc": "job_ts_freq_irc", "job_p_irc_freq": "job_p_irc", "job_r0": None, "job_r0_freq": "job_r0"}  # submit.sh
MEM_A2 = {"job_ts": 250, "job_ts_freq_irc": 250}  # first generation (spa_prepare 291de214): 180 for the other six
FRAMES = [("20000", "job_ts", "ts", True), ("36665", "job_ts_freq_irc", "irc", False),
          ("50892", "job_r_irc", "r_irc", False)]   # frame, stopped job, step it stopped in, folder still on generation 1

LOG = []
def say(s=""): print(s); LOG.append(s); sys.stdout.flush()
def stop(s): say("STOP: " + s); say("Nothing after this point has been done. Send Claude the whole output."); sys.exit(1)
def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""): h.update(b)
    return h.hexdigest()
def run(cmd, cwd=None, shell=False):
    p = subprocess.run(cmd, cwd=cwd, shell=shell, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, universal_newlines=True)
    return p.returncode, p.stdout
def now(): return datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S %Z").strip()
def tstr(t): return datetime.datetime.fromtimestamp(t).strftime("%Y-%m-%d %H:%M:%S")
def downstream(job):
    out, grow = [], True
    while grow:
        grow = False
        for j in JOBS:
            if j not in out and DEP[j] is not None and (DEP[j] == job or DEP[j] in out): out.append(j); grow = True
    return [j for j in JOBS if j in out]
def plan(frame, stop_job, stop_step, gen1):
    rerun = [stop_job] + downstream(stop_job)
    return {"frame": frame, "folder": "f%s_r8_a1" % frame, "rd": os.path.join(SD, "f%s_r8_a1" % frame),
            "stop_job": stop_job, "stop_step": stop_step, "gen1": gen1, "rerun": rerun,
            "kept": [j for j in JOBS if j not in rerun], "renamed": list(STEPS[stop_job]),
            "before_stop": STEPS[stop_job][:STEPS[stop_job].index(stop_step)],
            "waiting": [s for j in downstream(stop_job) for s in STEPS[j]]}
PLANS = [plan(*f) for f in FRAMES]

# ---- the committed inputs (first generation) and a generated folder's listing
def read_log(p):
    """{path: sha256} and {link: target} from a GENERATOR_LOG.txt's 'written in' block"""
    files, links, on = {}, {}, False
    for l in open(p):
        if l.startswith("written in "): on = True; continue
        if not on: continue
        m = re.match(r"^  ([0-9a-f]{64})  (\S+)$", l.rstrip("\n"))
        if m: files[m.group(2)] = m.group(1); continue
        m = re.match(r"^  link (\S+) -> (\S+)$", l.rstrip("\n"))
        if m: links[m.group(1)] = m.group(2)
    if not files or not links: stop("%s has no 'written in' block" % p)
    return files, links
def listing(d, hashed=True):
    """{relative path: sha256 (or mtime) or 'link -> target'} of every file and link under d"""
    out = {}
    for base, dirs, fs in os.walk(d):
        for n in dirs + fs:
            p = os.path.join(base, n); r = os.path.relpath(p, d)
            if os.path.islink(p): out[r] = "link -> " + os.readlink(p)
            elif os.path.isfile(p): out[r] = sha(p) if hashed else os.stat(p).st_mtime
    return out
def committed(P):
    return read_log(os.path.join(ST, "committed", P["folder"], "GENERATOR_LOG.txt"))
def log_core(p):
    """a GENERATOR_LOG.txt without its line naming every run of the generator call ("spa_prepare.py: N run(s) in this
    call: ..."), which depends on how many folders were generated together (spa_prepare.py line 130)"""
    return [l for l in open(p).read().splitlines() if not l.startswith("spa_prepare.py: ")]
def runs_line(p):
    return ([l for l in open(p).read().splitlines() if l.startswith("spa_prepare.py: ")] or ["(none)"])[0]
def mem_line_diff(a, b):
    """the lines that differ between two job scripts, as (old, new); None if they differ in line count"""
    A, B = open(a).read().splitlines(), open(b).read().splitlines()
    if len(A) != len(B): return None
    return [(x, y) for x, y in zip(A, B) if x != y]

# ---- PBS
def qstat_state(jid):
    rc, o = run(["qstat", "-f", jid])
    if rc != 0:
        if re.search(r"Unknown Job Id|Job has finished", o): return "gone"
        stop("PBS could not be asked about job %s (qstat -f: %s)" % (jid, o.strip()[:200]))
    m = re.search(r"^\s*job_state = (\S+)", o, re.M)
    if not m: stop("qstat -f %s printed no job_state" % jid)
    return "gone" if m.group(1) == "F" else m.group(1)
def queue_check():
    rc, o = run(["qstat", "-u", USER])
    if rc != 0: stop("qstat -u %s did not answer (%s)" % (USER, o.strip()[:200]))
    hits = [l for l in o.splitlines() if re.search(r"\bsa(20000|36665|50892)8", l)]
    if hits: stop("the queue lists a job of the three frames: %s" % hits[0].strip())
    rows = []
    for P in PLANS:
        for fn in ("SUBMITTED", "SUBMITTED.wave1"):
            p = os.path.join(P["rd"], fn)
            if not os.path.isfile(p): continue
            for l in open(p):
                t = l.split()
                if len(t) >= 2:
                    st = qstat_state(t[1])
                    if st != "gone": stop("%s %s %s is still known to PBS (state %s)" % (P["folder"], fn, t[0], st))
                    rows.append("%s %s %s %s: gone" % (P["folder"], fn, t[0], t[1]))
    say("   qstat answered; no job of the three frames in the queue; every id in their SUBMITTED files is unknown to PBS"
        " (%d ids)" % len(rows))
    return rows
def disk_check():
    rc, o = run(["df", "-Pk", SD])
    L = o.splitlines()
    if rc != 0 or len(L) < 2 or not L[1].split()[3].isdigit(): stop("df -Pk %s failed: %s" % (SD, o.strip()[:200]))
    free = int(L[1].split()[3])
    rc, o = run(["du", "-skx", os.path.expanduser("~")])
    if rc != 0 or not o.split() or not o.split()[0].isdigit(): stop("du -skx ~ failed: %s" % o.strip()[:200])
    left = DOC_QUOTA_KB - int(o.split()[0])
    qtxt = run(["quota", "-v", "-w"])[1].strip() if shutil.which("quota") else "quota: not installed"
    say("   disk: %.1f GB free (df -Pk); quota left %.1f GB (1 TB documented, less the home folder's %.1f GB); needed"
        " %.1f GB; quota(1): %s" % (free / GB, left / GB, (DOC_QUOTA_KB - left) / GB, NEED_KB / GB,
                                    (qtxt.replace("\n", " | ") or "(printed nothing)")[:200]))
    if min(free, left) < NEED_KB: stop("less than %.0f GB free or left in quota" % (NEED_KB / GB))

# ---- the state of a run folder (A4.1); p2 expects LEFT_QUEUE.txt as p1 wrote it
def record(rd, step):
    p = os.path.join(rd, step, "STAGE_RESULT.txt")
    return dict(l.rstrip("\n").split("=", 1) for l in open(p) if "=" in l) if os.path.isfile(p) else {}
def state_check(P, lq_expected=None):
    rd, (files, links) = P["rd"], committed(P)
    if not os.path.isdir(rd): stop("%s is missing" % rd)
    for x in ("a4_rerun", "SUBMITTED_stop1"):
        if os.path.exists(os.path.join(rd, x)): stop("%s/%s exists already" % (P["folder"], x))
    if glob.glob(os.path.join(rd, "*_stop1")): stop("%s already holds a _stop1 folder" % P["folder"])
    if os.path.exists(rd + "_stop1"): stop("%s_stop1 exists" % rd)
    lq = os.path.join(rd, "LEFT_QUEUE.txt")
    if lq_expected is None and os.path.exists(lq): stop("%s/LEFT_QUEUE.txt exists already" % P["folder"])
    if lq_expected is not None and (not os.path.isfile(lq) or sha(lq) != lq_expected):
        stop("%s/LEFT_QUEUE.txt is not the file p1 wrote" % P["folder"])
    sub = [l.split() for l in open(os.path.join(rd, "SUBMITTED")) if l.strip()]
    if [t[0] for t in sub] != JOBS: stop("%s/SUBMITTED does not list the eight jobs in order" % P["folder"])
    outs = sorted(os.path.basename(p)[:-8] for p in glob.glob(os.path.join(rd, "job_*.pbs.out")))
    if outs != sorted(P["kept"]): stop("%s: job outputs %s, expected those of the kept jobs %s" % (P["folder"], outs, P["kept"]))
    for j in P["kept"]:
        t = open(os.path.join(rd, j + ".pbs.out"), errors="replace").read()
        if "end_job=" not in t or "PBS: job killed" in t: stop("%s/%s.pbs.out did not end normally" % (P["folder"], j))
        for s in STEPS[j]:
            if record(rd, s).get("status") != "PASS": stop("%s %s: no PASS record" % (P["folder"], s))
    for s in P["before_stop"]:
        if record(rd, s).get("status") != "PASS": stop("%s %s: no PASS record" % (P["folder"], s))
    if os.path.exists(os.path.join(rd, P["stop_step"], "STAGE_RESULT.txt")):
        stop("%s %s has a record: not the stop A4.1 describes" % (P["folder"], P["stop_step"]))
    for p, h in files.items():                       # every generated input still in place, byte for byte
        if p.startswith("job_") and not P["gen1"]: continue        # on hpc1 these are A3's; step 4 compares them
        q = os.path.join(rd, p)
        if not os.path.isfile(q) or sha(q) != h: stop("%s/%s is not the committed input" % (P["folder"], p))
    for l, t in links.items():
        q = os.path.join(rd, l)
        if not os.path.islink(q) or os.readlink(q) != t: stop("%s/%s is not the generator's link" % (P["folder"], l))
    for s in P["waiting"]:                           # the waiting jobs never began: only the generator's files
        have = set(os.path.join(s, r) for r in listing(os.path.join(rd, s)))
        want = set(p for p in list(files) + list(links) if p.startswith(s + "/"))
        if have != want: stop("%s/%s holds more than the generator's files: %s" % (P["folder"], s, sorted(have - want)[:4]))
    mine = []                                        # files the stopped job wrote
    for s in P["renamed"]:
        for r, v in listing(os.path.join(rd, s), hashed=False).items():
            p = os.path.join(s, r)
            if p in files or p in links or not isinstance(v, float): continue
            mine.append((v, p))
    if not any(p.startswith(P["stop_step"] + "/") for t, p in mine):
        stop("%s/%s holds nothing the job wrote: A4.3 does not list it" % (P["folder"], P["stop_step"]))
    mine.sort()
    return {"sub": dict((t[0], t[1]) for t in sub), "first": mine[0], "last": mine[-1], "n": len(mine)}

def hostnames(P):
    found = []
    for s in P["renamed"]:
        for p in sorted(glob.glob(os.path.join(P["rd"], s, "**", "*.hostnames"), recursive=True)):
            found.append("%s: %s" % (os.path.relpath(p, P["rd"]), " ".join(open(p, errors="replace").read().split())))
    return found or ["no *.hostnames file"]

# ---- reader run 2: the old and new reports must differ only where A4.5 allows
ALLOWED_PREFIX = ("SP PACKAGE (", "ATTRITION (A2.2):", "THE PHASE 1 BARRIER", "per-frame table written:",
                  "  20000 ", "  36665 ", "  50892 ")
def compare_reports(old_lines, new_lines):
    if len(old_lines) != len(new_lines): return ["the reports have %d and %d lines" % (len(old_lines), len(new_lines))]
    return ["line %d: %s" % (i + 1, b[:100]) for i, (a, b) in enumerate(zip(old_lines, new_lines))
            if a != b and not b.startswith(ALLOWED_PREFIX)]
def compare_tables(old_p, new_p):
    O = [l.rstrip("\n").split("\t") for l in open(old_p)]; N = [l.rstrip("\n").split("\t") for l in open(new_p)]
    if len(O) != len(N): return ["the tables have %d and %d lines" % (len(O), len(N))], {}
    head, bad, states = O[1], [], {}
    if N[1] != head: return ["the table headers differ"], {}
    for o, n in zip(O[2:], N[2:]):
        r = dict(zip(head, n)); ro = dict(zip(head, o))
        key = (r["frame"], r["surroundings"])
        for c in head:
            if ro[c] == r[c]: continue
            if key in (("20000", "md"), ("36665", "md"), ("50892", "md")) and c in ("state", "why"): continue
            bad.append("%s %s column %s: %s -> %s" % (key[0], key[1], c, ro[c][:40], r[c][:40]))
        if key[1] == "md": states[key[0]] = (r["state"], r["failed_step"])
    return bad, states

# ======================================================================================================================
def p1():
    say("a4r.py p1 (SP_AMENDMENT4.txt A4.6 steps 1-4) on %s, %s; python %s" % (os.uname()[1], now(), sys.version.split()[0]))
    os.chdir(ROOT)
    say("== 1. checks (nothing is written in this step)")
    if sha(os.path.join(SD, "spa_package.py")) != OLD: stop("SD's spa_package.py is not the committed 64d1efb6")
    for f, h in SRC.items():
        if sha(os.path.join(SD, f)) != h: stop("SD's %s is not %s" % (f, h[:8]))
    if sha(os.path.join(ROOT, BANDSR)) != BANDS_SHA: stop("c4_bands.tsv is not f5c5d2da")
    if sha(os.path.join(ST, "spa_package.py")) != NEW: stop("the staged spa_package.py is not 498a2142")
    for p in (OUT, GEN, SUP, OUT2):
        if os.path.exists(p): stop("%s exists already" % p)
    say("   sources: spa_package.py 64d1efb6 (committed), spa_package_stats.py, spa_report.py, spa_stage.py, spa_prepare.py,"
        " c4_bands.tsv as SP_AMENDMENT4.txt records; the staged amended spa_package.py 498a2142")
    qrows = queue_check()
    info = {}
    for P in PLANS:
        info[P["frame"]] = state_check(P)
        say("   %s: as A4.1 describes - kept and passed: %s; stopped: %s in %s (no job output, no record); never began: %s"
            % (P["folder"], ", ".join(P["kept"]), P["stop_job"], P["stop_step"], ", ".join(P["rerun"][1:]) or "-"))
    disk_check()
    os.makedirs(OUT)
    say("== 2. the stopped jobs (reported only)")
    for P in PLANS:
        I = info[P["frame"]]
        say("   %s %s (PBS id %s): first file written %s (%s), last %s (%s); %.1f h; %d files" % (
            P["folder"], P["stop_job"], I["sub"][P["stop_job"]], tstr(I["first"][0]), I["first"][1], tstr(I["last"][0]),
            I["last"][1], (I["last"][0] - I["first"][0]) / 3600.0, I["n"]))
        for h in hostnames(P): say("      node: " + h)
    say("== 3. LEFT_QUEUE.txt (A4.3), the amended reader, reader run 2")
    for P in PLANS:
        I = info[P["frame"]]
        txt = ("# LEFT_QUEUE.txt (SP_AMENDMENT2.txt A2.2; SP_AMENDMENT4.txt A4.3): jobs of this run folder that left the queue\n"
               "# without their last line and without a record for their step. Written %s on hpc1 by a4r.py p1.\n"
               "%s %s left the queue: no job output; no record for %s; %s/ holds output the job wrote (first %s, last %s);"
               " unknown to PBS\n" % (now(), P["stop_job"], I["sub"][P["stop_job"]], P["stop_step"], P["stop_step"],
                                      tstr(I["first"][0]), tstr(I["last"][0])))
        with open(os.path.join(P["rd"], "LEFT_QUEUE.txt"), "x") as fh: fh.write(txt)
        shutil.copyfile(os.path.join(P["rd"], "LEFT_QUEUE.txt"), os.path.join(OUT, "LEFT_QUEUE_%s.txt" % P["folder"]))
        say("   %s/LEFT_QUEUE.txt: %s %s" % (P["folder"], P["stop_job"], I["sub"][P["stop_job"]]))
    os.makedirs(SUP)
    for f in ("spa_package.py", "spa_report.py", "spa_package_stats.py"): shutil.copy2(os.path.join(SD, f), os.path.join(SUP, f))
    if sha(os.path.join(SUP, "spa_package.py")) != OLD: stop("the superseded copy is not 64d1efb6")
    shutil.copyfile(os.path.join(ST, "spa_package.py"), os.path.join(SD, "spa_package.py.a4part"))
    if sha(os.path.join(SD, "spa_package.py.a4part")) != NEW: stop("the amended spa_package.py did not copy correctly")
    os.replace(os.path.join(SD, "spa_package.py.a4part"), os.path.join(SD, "spa_package.py"))
    say("   SD's spa_package.py is now 498a2142; the committed 64d1efb6 is kept as superseded_a4/spa_package.py (with"
        " copies of spa_report.py and spa_package_stats.py beside it, which it imports)")
    rc, o = run([sys.executable, os.path.join(ST, "test_spa_package_a4.py"), SUP, SD])
    open(os.path.join(OUT, "TEST_A4.txt"), "w").write(o)
    say("   test_spa_package_a4.py (python %s): %s" % (sys.version.split()[0], (o.strip().splitlines() or ["no output"])[-1]))
    if rc != 0: stop("test_spa_package_a4.py failed on hpc1 (TEST_A4.txt)")
    rc, o = run([sys.executable, SDR + "/spa_package.py", "selftest"], cwd=ROOT)
    open(os.path.join(OUT, "SELFTEST.txt"), "w").write(o)
    if rc != 0: stop("selftest failed (SELFTEST.txt)")
    say("   selftest: %s" % o.strip().splitlines()[-1])
    if os.environ.get("A4R_SKIP_READER"):
        say("   REHEARSAL: the readers are not run")
        states = {"20000": ("stopped", "ts"), "36665": ("stopped", "irc"), "50892": ("stopped", "r_irc")}
    else:
        rc, o = run("%s %s/spa_report.py %s/f*_r8_a1 %s/f*_r8_ci_a1" % (sys.executable, SDR, SDR, SDR), cwd=ROOT, shell=True)
        open(os.path.join(OUT, "SPA_REPORT_ALL.txt"), "w").write(o)
        say("   spa_report.py on every run folder: exit %d; %s" % (rc, (o.strip().splitlines() or ["-"])[-1][:100]))
        rc, o = run([sys.executable, SDR + "/superseded_a4/spa_package.py", SDR, BANDSR, OUTR + "/OLD_READER_TABLE.tsv"], cwd=ROOT)
        open(os.path.join(OUT, "OLD_READER_REPORT.txt"), "w").write(o)
        if rc != 0: stop("the committed reader stopped (OLD_READER_REPORT.txt)")
        rc, o = run([sys.executable, SDR + "/spa_package.py", SDR, BANDSR, OUTR + "/SP_PACKAGE_TABLE.tsv"], cwd=ROOT)
        open(os.path.join(OUT, "SP_PACKAGE_REPORT.txt"), "w").write(o)
        if rc != 0: stop("the amended reader stopped (SP_PACKAGE_REPORT.txt)")
        r1 = open(os.path.join(ST, "r1", "SP_PACKAGE_REPORT.txt")).read().splitlines()
        ol = open(os.path.join(OUT, "OLD_READER_REPORT.txt")).read().splitlines()
        if r1[:-1] != ol[:-1] or sha(os.path.join(ST, "r1", "SP_PACKAGE_TABLE.tsv")) != sha(os.path.join(OUT, "OLD_READER_TABLE.tsv")):
            stop("the committed reader no longer gives reader run 1's output: the run folders changed since run 1")
        say("   the committed reader still gives reader run 1's report and table exactly (the run folders read as they did)")
        bad = compare_reports(ol, open(os.path.join(OUT, "SP_PACKAGE_REPORT.txt")).read().splitlines())
        tb, states = compare_tables(os.path.join(OUT, "OLD_READER_TABLE.tsv"), os.path.join(OUT, "SP_PACKAGE_TABLE.tsv"))
        if bad or tb: stop("the amended reader differs where A4.5 does not allow it: %s" % "; ".join((bad + tb)[:5]))
        say("   old against new: they differ only in the header lines and the three frames' state and reason (A4.5)")
    for P in PLANS:
        if states.get(P["frame"]) != ("stopped", P["stop_step"]):
            stop("reader run 2 does not show %s as stopped in %s: %s" % (P["frame"], P["stop_step"], states.get(P["frame"])))
    say("   reader run 2: 20000 stopped (ts), 36665 stopped (irc), 50892 stopped (r_irc), each with A4.2's instruction")
    say("== 4. a fresh generation and its comparisons")
    if os.environ.get("A4R_FAKEGEN"):
        say("   REHEARSAL: the generation is copied from %s" % os.environ["A4R_FAKEGEN"])
        shutil.copytree(os.environ["A4R_FAKEGEN"], GEN, symlinks=True)
        o = "".join("written: %s (27 files, 9 links)\n" % os.path.join(GEN, P["folder"]) for P in PLANS)
    else:
        rc, o = run([sys.executable, SD + "/spa_prepare.py", ST + "/expected_package.sha256", GEN] +
                    ["%s:8:md" % P["frame"] for P in PLANS], cwd=ROOT)
        if rc != 0: open(os.path.join(OUT, "GENERATION.txt"), "w").write(o); stop("the generator stopped (GENERATION.txt)")
    open(os.path.join(OUT, "GENERATION.txt"), "w").write(o)
    rows = gen_compare()
    open(os.path.join(OUT, "GEN_LISTING.txt"), "w").write("\n".join(rows) + "\n")
    open(os.path.join(OUT, "QSTAT_P1.txt"), "w").write("\n".join(qrows) + "\n")
    finish(OUT, "A4_P1_RECORD.txt", "A4R_P1_DONE " + OUTR)

def gen_compare():
    """A4.6 step 4 as SP_AMENDMENT4_ERRATUM1.txt states it: the fresh generation against the committed inputs and the run
    folders on hpc1; stops at any difference of another kind"""
    rows = []
    for P in PLANS:
        g = os.path.join(GEN, P["folder"]); L = listing(g)
        if len(L) != 36: stop("%s: the generation holds %d files and links, not 36" % (P["folder"], len(L)))
        gf, gl = read_log(os.path.join(g, "GENERATOR_LOG.txt"))
        for p, h in gf.items():
            if L.get(p) != h: stop("%s/%s does not match the generation's own log" % (P["folder"], p))
        cf, cl = committed(P)
        if set(cf) | set("link:" + l for l in cl) != set(gf) | set("link:" + l for l in gl) or cl != gl:
            stop("%s: the generation's paths or links differ from the committed ones" % P["folder"])
        nj = 0; logline = ""
        for p, h in cf.items():
            if p.startswith("job_") and p != "job_ts.pbs":
                d = mem_line_diff(os.path.join(ST, "committed", P["folder"], p), os.path.join(g, p))
                old_mem = MEM_A2.get(p[:-4], 180)
                if d != [("#PBS -l select=1:ncpus=16:mem=%dgb" % old_mem, "#PBS -l select=1:ncpus=16:mem=64gb")]:
                    stop("%s/%s differs from the committed script other than in its memory line: %s" % (P["folder"], p, d))
                nj += 1
            elif L[p] != h: stop("%s/%s differs from the committed input" % (P["folder"], p))
        for p, v in sorted(L.items()):
            q = os.path.join(P["rd"], p)
            here = ("link -> " + os.readlink(q)) if os.path.islink(q) else (sha(q) if os.path.isfile(q) else "missing")
            if here == v: continue
            if P["gen1"] and p == "GENERATOR_LOG.txt" and \
                    here == sha(os.path.join(ST, "committed", P["folder"], "GENERATOR_LOG.txt")): continue
            if not P["gen1"] and p == "GENERATOR_LOG.txt" and log_core(q) == log_core(os.path.join(g, p)):
                logline = "%s | %s" % (runs_line(q)[:44], runs_line(os.path.join(g, p))[:44]); continue
            if P["gen1"] and p.startswith("job_") and p != "job_ts.pbs" and here == cf.get(p): continue  # generation 1
            stop("%s/%s on hpc1 differs from the generation (%s)" % (P["folder"], p, here[:16]))
        for p, v in sorted(L.items()): rows.append("%s %s/%s" % (v, P["folder"], p))
        say("   %s: 36 files and links; against the committed inputs every file is the same except the %d job scripts A3.2"
            " changed, each in its memory line only; against the run folder on hpc1 %s" % (P["folder"], nj,
            "the same seven scripts and GENERATOR_LOG.txt differ (the folder is still on generation 1, as committed)"
            if P["gen1"] else ("every file and link is the same except GENERATOR_LOG.txt's run-list line, which names the"
                               " folders generated in one call (on hpc1 | now: %s)" % logline) if logline else
            "every file and link is the same, GENERATOR_LOG.txt included"))
    return rows

def finish(out, name, last):
    say(last)
    open(os.path.join(out, name), "w").write("\n".join(LOG) + "\n")
    names = sorted(n for n in os.listdir(out) if n != "SHA256SUMS")
    open(os.path.join(out, "SHA256SUMS"), "w").write("".join("%s  %s\n" % (sha(os.path.join(out, n)), n) for n in names))

# ======================================================================================================================
def p2():
    say("a4r.py p2 (SP_AMENDMENT4.txt A4.6 steps 5-6) on %s, %s; python %s" % (os.uname()[1], now(), sys.version.split()[0]))
    os.chdir(ROOT)
    say("== checks again (nothing is written until all pass)")
    if sha(os.path.join(SD, "spa_package.py")) != NEW: stop("SD's spa_package.py is not 498a2142: p1 has not run")
    if sha(os.path.join(SUP, "spa_package.py")) != OLD: stop("superseded_a4/spa_package.py is not 64d1efb6")
    for f, h in SRC.items():
        if sha(os.path.join(SD, f)) != h: stop("SD's %s is not %s" % (f, h[:8]))
    if os.path.exists(OUT2): stop("%s exists already: p2 has run" % OUT2)
    sums = [l.split() for l in open(os.path.join(OUT, "SHA256SUMS")) if l.strip()]
    for h, n in sums:
        if sha(os.path.join(OUT, n)) != h: stop("p1's output %s has changed" % n)
    if open(os.path.join(OUT, "A4_P1_RECORD.txt")).read().splitlines()[-1] != "A4R_P1_DONE " + OUTR: stop("p1 did not finish")
    for l in open(os.path.join(OUT, "GEN_LISTING.txt")):
        v, p = l.rstrip("\n").rsplit(" ", 1)
        q = os.path.join(GEN, p)
        here = ("link -> " + os.readlink(q)) if os.path.islink(q) else (sha(q) if os.path.isfile(q) else "missing")
        if here != v: stop("the generation has changed since p1: %s" % p)
    say("   amended reader in place; p1's output and the generation unchanged since p1")
    queue_check()
    for P in PLANS:
        P["info"] = state_check(P, lq_expected=sha(os.path.join(OUT, "LEFT_QUEUE_%s.txt" % P["folder"])))
        g = os.path.join(GEN, P["folder"])
        for j in JOBS:
            here = sha(os.path.join(P["rd"], j + ".pbs"))
            want = committed(P)[0][j + ".pbs"] if P["gen1"] else sha(os.path.join(g, j + ".pbs"))
            if here != want: stop("%s/%s.pbs changed since p1" % (P["folder"], j))
        say("   %s: as p1 left it" % P["folder"])
    disk_check()
    os.makedirs(OUT2)
    say("== 5. renames, fresh step folders, a4_rerun/ (A4.2 a, b)")
    for P in PLANS:
        rd, g = P["rd"], os.path.join(GEN, P["folder"])
        for s in P["renamed"]:
            os.rename(os.path.join(rd, s), os.path.join(rd, s + "_stop1"))
        os.rename(os.path.join(rd, "LEFT_QUEUE.txt"), os.path.join(rd, P["stop_step"] + "_stop1", "LEFT_QUEUE.txt"))
        for s in P["renamed"]:
            shutil.copytree(os.path.join(g, s), os.path.join(rd, s), symlinks=True)
            a, b = listing(os.path.join(g, s)), listing(os.path.join(rd, s))
            if a != b: stop("%s/%s did not copy exactly from the generation" % (P["folder"], s))
        os.mkdir(os.path.join(rd, "a4_rerun"))
        for f in [j + ".pbs" for j in P["rerun"]] + ["GENERATOR_LOG.txt"]:
            shutil.copyfile(os.path.join(g, f), os.path.join(rd, "a4_rerun", f))
            if sha(os.path.join(rd, "a4_rerun", f)) != sha(os.path.join(g, f)): stop("a4_rerun/%s did not copy" % f)
            if f.endswith(".pbs"): os.chmod(os.path.join(rd, "a4_rerun", f), 0o755)
        with open(os.path.join(rd, "a4_rerun", "RERUN_A4.txt"), "x") as fh:
            fh.write("%s: re-run under SP_AMENDMENT4.txt A4.2 after a machinery stop in %s (%s), written %s by a4r.py p2.\n"
                     "renamed with _stop1: %s (and %s's LEFT_QUEUE.txt line moved into %s_stop1/)\n"
                     "fresh step folders from the generation in staging/a4r_20261201/gen: %s\n"
                     "jobs re-run (the job scripts in this folder, from that generation; A3's memory requests): %s\n"
                     "jobs kept with their records: %s\n" % (
                         P["folder"], P["stop_job"], P["stop_step"], now(), ", ".join(P["renamed"]), P["stop_job"],
                         P["stop_step"], ", ".join(P["renamed"]), ", ".join(P["rerun"]), ", ".join(P["kept"])))
        say("   %s: renamed %s; fresh %s; a4_rerun/ holds %d job scripts" % (
            P["folder"], ", ".join(s + " -> " + s + "_stop1" for s in P["renamed"]), ", ".join(P["renamed"]), len(P["rerun"])))
    if not os.environ.get("A4R_SKIP_READER"):
        for P in PLANS:          # the amended reader must now see a re-run frame waiting for its jobs
            code = ("import sys; sys.path.insert(0, %r); import spa_package as S; o = S.frame(%r); "
                    "print('A4R', o['state'], o['failed_step'], ','.join(o['rerun']))" % (SD, P["rd"]))
            rc, o = run([sys.executable, "-c", code], cwd=ROOT)
            got = [l for l in o.splitlines() if l.startswith("A4R ")]
            want = "A4R not finished %s %s" % ([s for s in ("ts", "ts_freq", "irc", "r_irc", "r_irc_freq") if s in
                                                 [x for j in P["rerun"] for x in STEPS[j]]][0], ",".join(P["renamed"]))
            if rc != 0 or got != [want]: stop("the reader does not see %s as a re-run frame waiting: %s" % (P["folder"], got or o[-200:]))
            say("   reader: %s %s" % (P["folder"], got[0][4:]))
    say("== 6. submission (A4.2 c)")
    for P in PLANS:
        rd, a = P["rd"], os.path.join(P["rd"], "a4_rerun")
        old = P["info"]["sub"]
        os.rename(os.path.join(rd, "SUBMITTED"), os.path.join(rd, "SUBMITTED_stop1"))
        new = {}
        part = os.path.join(a, "SUBMITTED_A4.partial")
        open(part, "x").close()
        for j in P["rerun"]:
            cmd = ["qsub"] + (["-W", "depend=afterok:" + new[DEP[j]]] if DEP[j] in new else []) + [os.path.join(a, j + ".pbs")]
            rc, o = run(cmd, cwd=a)
            jid = o.strip().splitlines()[-1].strip() if o.strip() else ""
            if rc != 0 or not re.match(r"^\d+\.\S+$", jid):
                stop("qsub %s for %s failed (%s). %s/a4_rerun/SUBMITTED_A4.partial lists what was queued; run 'qstat -u %s'"
                     " and send Claude that too, BEFORE running anything again" % (j, P["folder"], o.strip()[:200], P["folder"], USER))
            new[j] = jid
            with open(part, "a") as fh: fh.write("%s %s\n" % (j, jid))
        os.rename(part, os.path.join(a, "SUBMITTED_A4"))
        with open(os.path.join(rd, "SUBMITTED"), "x") as fh:
            for j in JOBS: fh.write("%s %s\n" % (j, new.get(j, old[j])))
        say("   %s: %s" % (P["folder"], ", ".join("%s %s%s" % (j, new[j], "" if DEP[j] not in new else " (afterok " + DEP[j] + ")")
                                                 for j in P["rerun"])))
        for f in ("SUBMITTED", "SUBMITTED_stop1", "a4_rerun/SUBMITTED_A4", "a4_rerun/RERUN_A4.txt"):
            shutil.copyfile(os.path.join(rd, f), os.path.join(OUT2, "%s_%s" % (P["folder"], f.replace("/", "_"))))
    rc, o = run(["qstat", "-u", USER])
    open(os.path.join(OUT2, "QSTAT_AFTER.txt"), "w").write(o)
    n = sum(1 for l in o.splitlines() if re.search(r"\bsa(20000|36665|50892)8", l))
    say("   qstat -u now lists %d job(s) of the three frames (13 submitted)" % n)
    finish(OUT2, "A4_P2_RECORD.txt", "A4R_P2_DONE " + os.path.relpath(OUT2, ROOT))

# ======================================================================================================================
def p1b():
    say("a4r.py p1b (SP_AMENDMENT4.txt A4.6 step 4, resuming p1's run of 1 December 19:36, which stopped in step 4) on %s,"
        " %s; python %s" % (os.uname()[1], now(), sys.version.split()[0]))
    say("Steps 1-3 ran in that run; its printout is committed beside this record as A4R_P1_PRINTOUT_run1.txt.")
    os.chdir(ROOT)
    say("== what steps 1-3 left, checked")
    if sha(os.path.join(SD, "spa_package.py")) != NEW: stop("SD's spa_package.py is not 498a2142")
    for f, h in [("spa_package.py", OLD), ("spa_report.py", SRC["spa_report.py"]), ("spa_package_stats.py", SRC["spa_package_stats.py"])]:
        if sha(os.path.join(SUP, f)) != h: stop("superseded_a4/%s is not %s" % (f, h[:8]))
    for f, h in SRC.items():
        if sha(os.path.join(SD, f)) != h: stop("SD's %s is not %s" % (f, h[:8]))
    if sha(os.path.join(ROOT, BANDSR)) != BANDS_SHA: stop("c4_bands.tsv is not f5c5d2da")
    if os.path.exists(OUT2): stop("%s exists already" % OUT2)
    need = ["LEFT_QUEUE_%s.txt" % P["folder"] for P in PLANS] + ["TEST_A4.txt", "SELFTEST.txt", "SPA_REPORT_ALL.txt",
            "OLD_READER_REPORT.txt", "OLD_READER_TABLE.tsv", "SP_PACKAGE_REPORT.txt", "SP_PACKAGE_TABLE.tsv", "GENERATION.txt"]
    for n in need:
        if not os.path.isfile(os.path.join(OUT, n)): stop("p1 did not leave %s" % n)
    for n in ("A4_P1_RECORD.txt", "SHA256SUMS", "GEN_LISTING.txt", "QSTAT_P1.txt"):
        if os.path.exists(os.path.join(OUT, n)): stop("%s exists: p1 or p1b finished already" % n)
    last = lambda n: (open(os.path.join(OUT, n)).read().strip().splitlines() or [""])[-1]
    if last("TEST_A4.txt") != "19 cases, 0 failed": stop("TEST_A4.txt does not end '19 cases, 0 failed'")
    if not last("SELFTEST.txt").startswith("selftest: 53 values, all agree"): stop("SELFTEST.txt does not show 53 of 53")
    r1 = open(os.path.join(ST, "r1", "SP_PACKAGE_REPORT.txt")).read().splitlines()
    ol = open(os.path.join(OUT, "OLD_READER_REPORT.txt")).read().splitlines()
    if r1[:-1] != ol[:-1] or sha(os.path.join(ST, "r1", "SP_PACKAGE_TABLE.tsv")) != sha(os.path.join(OUT, "OLD_READER_TABLE.tsv")):
        stop("the committed reader's output in p1 is not reader run 1's")
    bad = compare_reports(ol, open(os.path.join(OUT, "SP_PACKAGE_REPORT.txt")).read().splitlines())
    tb, states = compare_tables(os.path.join(OUT, "OLD_READER_TABLE.tsv"), os.path.join(OUT, "SP_PACKAGE_TABLE.tsv"))
    if bad or tb: stop("reader run 2 differs where A4.5 does not allow it: %s" % "; ".join((bad + tb)[:5]))
    for P in PLANS:
        if states.get(P["frame"]) != ("stopped", P["stop_step"]): stop("reader run 2 does not show %s stopped" % P["frame"])
    gl = open(os.path.join(OUT, "GENERATION.txt")).read()
    for P in PLANS:
        if not re.search(r"^written: %s \(" % re.escape(os.path.join(GEN, P["folder"])), gl, re.M):
            stop("GENERATION.txt does not show %s written" % P["folder"])
    say("   the amended reader in place (superseded_a4/ holds 64d1efb6 with its imports); TEST_A4 19 of 19; selftest 53 of"
        " 53; the committed reader gave reader run 1's report and table exactly; reader run 2 differs from it only where"
        " A4.5 allows and shows 20000, 36665 and 50892 stopped; the generator wrote the three folders")
    say("== step 1's checks again")
    qrows = queue_check()
    for P in PLANS:
        state_check(P, lq_expected=sha(os.path.join(OUT, "LEFT_QUEUE_%s.txt" % P["folder"])))
        say("   %s: as A4.1 describes, with p1's LEFT_QUEUE.txt" % P["folder"])
    disk_check()
    say("== 4. the generation's comparisons (A4.6 step 4 as SP_AMENDMENT4_ERRATUM1.txt states it)")
    rows = gen_compare()
    open(os.path.join(OUT, "GEN_LISTING.txt"), "w").write("\n".join(rows) + "\n")
    open(os.path.join(OUT, "QSTAT_P1.txt"), "w").write("\n".join(qrows) + "\n")
    finish(OUT, "A4_P1_RECORD.txt", "A4R_P1_DONE " + OUTR)

if __name__ == "__main__":
    if sys.argv[1:] == ["p1"]: p1()
    elif sys.argv[1:] == ["p1b"]: p1b()
    elif sys.argv[1:] == ["p2"]: p2()
    else: sys.exit(__doc__)
