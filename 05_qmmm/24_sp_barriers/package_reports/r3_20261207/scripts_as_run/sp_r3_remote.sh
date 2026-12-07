#!/usr/bin/env bash
# sp_r3_remote.sh - the hpc1 part of block R3 (7 December 2026). Started by blocks/R3.sh; it runs detached on hpc1 and
# writes its progress to staging/r3_20261207/REMOTE_LOG.txt, which R3.sh shows on the PC.
#
# What it does, in order (SP_AMENDMENT4.txt A4.7, SP_AMENDMENT2.txt A2.9 and A2.10, SP_C1_THERMAL.txt C1.6, C1.8):
#   1. checks, with nothing written outside the staging folder;
#   2. puts sp_thermo.py and test_sp_thermo.py beside spa_package.py (new files; nothing is overwritten);
#   3. the selftests and test_sp_thermo.py under hpc1's Python (C1.8: "Before the first reader run, they are run on hpc1");
#   4. the collection: a sha256 manifest and one archive of the three re-run folders, for the drive (A2.10, A4.7);
#   5. frame 36665's two ts_freq records side by side (A4.7);
#   6. reader run 3: spa_report.py, spa_package.py (A2.9) and sp_thermo.py with --f820 (C1.6);
#   7. the record: package_reports/r3_20261207/.
# A check that fails before step 6 stops it (SP_R3_REMOTE_STOPPED, the reason in staging/r3_20261207/STOPPED). From
# step 6 on it does not stop: whatever the reader and sp_thermo.py print is kept (A2.9: "each output is committed
# whatever it shows"). It prints no energy, barrier or thermal value to its log: R3.sh shows the verdict lines only
# after the commit. It changes and deletes no file an ORCA job wrote. No heredocs (they fail on hpc1).
set -uo pipefail
RH="${R3_RH:-/home/18660916/system_development}"          # R3_* only for the rehearsal off hpc1
USERID="${R3_USER:-18660916}"
T=05_qmmm/24_sp_barriers
BANDS=05_qmmm/23_c4_reactant/c4_bands.tsv
F820_TS=05_qmmm/18c_reduced_region/ts_reduced.out
F820_R=05_qmmm/18e_reactant_reduced/reactant_freq.out
SD="$RH/$T"
IN="$SD/staging/r3_in"
ST="$SD/staging/r3_20261207"
W="$ST/work"
OUTREL="$T/package_reports/r3_20261207"
OUT="$RH/$OUTREL"
ARC=a4_rerun_folders_20261207.tar.gz
FOLDERS="f20000_r8_a1 f36665_r8_a1 f50892_r8_a1"
NEED_KB="${R3_NEED_KB:-10000000}"                          # 10 GB free before the archive is made

sha() { sha256sum "$1" | cut -d' ' -f1; }
say() { echo "== $*"; }
stop() {
  echo "SP_R3_REMOTE_STOPPED: $*"
  if [ -d "$ST" ]; then echo "$*" > "$ST/STOPPED"; fi
  exit 1
}

cd "$RH" || { echo "SP_R3_REMOTE_STOPPED: $RH not found"; exit 1; }
[ -d "$SD" ] || { echo "SP_R3_REMOTE_STOPPED: $SD not found"; exit 1; }
[ ! -e "$ST" ] || { echo "SP_R3_REMOTE_STOPPED: $ST exists already (an earlier start of this block). Nothing was done now."; exit 1; }
[ ! -e "$OUT" ] || { echo "SP_R3_REMOTE_STOPPED: $OUT exists already. Nothing was done now."; exit 1; }
mkdir "$ST" || { echo "SP_R3_REMOTE_STOPPED: could not make $ST"; exit 1; }
echo $$ > "$ST/PID"
exec >> "$ST/REMOTE_LOG.txt" 2>&1
mkdir "$W" || stop "could not make $W"
say "sp_r3_remote.sh on $(hostname), $(date '+%Y-%m-%d %H:%M:%S %Z'); $(python3 --version 2>&1)"

# --------------------------------------------------------------------------------------------------- 1. checks
say "1. checks (nothing is written outside staging/r3_20261207 until all pass)"
chk() {   # chk <path relative to RH> <sha256>
  [ -f "$1" ] || stop "missing: $1"
  [ "$(sha "$1")" = "$2" ] || stop "sha256 differs from the record: $1"
  echo "   ok  $1"
}
chk "$T/spa_package.py"       498a2142fbd077be988a749a70224dbb8518ce73929e3d84cdd27d5f00b5b132
chk "$T/spa_package_stats.py" dcd2bced2d91b39bad75006826e45f97af8e38b152a99223e52966d4e9e64fbd
chk "$T/spa_report.py"        c1e376625d17943f5fec546803d9865047a234aabbf1073d9fafb4a1d95b0782
chk "$T/spa_stage.py"         eedf52fd15db6847a6c56d335a528e92cf9e75f907f029b1e6a60537b4506181
chk "$BANDS"                  f5c5d2da15a9145ba364ef187ef077aedfc9e47c2189cdaf8662470dde756d34
chk "$F820_TS"                e1161797f2f3ab88eb821817882922f968e7edd23cffe571dfc3cfe42793933d
chk "$F820_R"                 11d62793f207fa8ebfa04b40e82f9d3aa64f184e02539ba85e54758b1ab25e14
SHA_TH=98070c3b4533389360ec0307e98dc2a2b53c9b13d33f8add09229234c87f49f0
SHA_TT=5af968faed70e826f1f05b69703a4595f9c4423a50684e8849775e5f777eebc4
chk "$T/staging/r3_in/sp_thermo.py"      $SHA_TH
chk "$T/staging/r3_in/test_sp_thermo.py" $SHA_TT
for f in sp_thermo.py test_sp_thermo.py; do
  if [ -e "$SD/$f" ]; then
    [ "$(sha "$SD/$f")" = "$(sha "$IN/$f")" ] || stop "$T/$f exists already and differs from the committed one"
    echo "   $T/$f is in place already, identical"
  fi
done

n_md=$(ls -1d "$SD"/f*_r8_a1 2>/dev/null | wc -l); n_ci=$(ls -1d "$SD"/f*_r8_ci_a1 2>/dev/null | wc -l)
echo "   run folders: $n_md md, $n_ci ci"
[ "$n_md" = 30 ] || stop "expected 30 md run folders, found $n_md"
[ "$n_ci" = 3 ] || stop "expected 3 ci run folders, found $n_ci"
[ -d "$SD/package_reports" ] && [ -w "$SD/package_reports" ] || stop "$T/package_reports is missing or not writable"

# the queue: qstat must answer and list no package job (A2.9: "once every package job has ended")
if ! qstat -u "$USERID" > "$W/QSTAT.txt" 2>&1; then stop "qstat did not answer ($(head -n 1 "$W/QSTAT.txt"))"; fi
nq=0; nid=0
for s in "$SD"/f*_r8_a1/SUBMITTED "$SD"/f*_r8_ci_a1/SUBMITTED; do
  if [ ! -f "$s" ]; then echo "   note: no SUBMITTED in $(basename "$(dirname "$s")"); its job ids are not checked"; continue; fi
  while read -r job id rest; do
    [ -n "${id:-}" ] || continue
    nid=$((nid+1)); num=${id%%.*}
    if grep -q "^$num[.[:space:]]" "$W/QSTAT.txt"; then nq=$((nq+1)); echo "   IN THE QUEUE: $(basename "$(dirname "$s")") $job $id"; fi
  done < "$s"
done
echo "   qstat answered; package job ids checked: $nid; listed by qstat: $nq"
[ "$nq" = 0 ] || stop "a package job is still in the queue"

# the 13 re-run jobs: each must have ended with its last line; none may have vanished (A4.3, A4.7)
: > "$W/RERUN_JOBS.txt"
echo "# the re-run jobs of SP_AMENDMENT4.txt A4.2, as found on $(date '+%Y-%m-%d %H:%M:%S'): folder, job, PBS id, state of the job output, walltime, each step's record" >> "$W/RERUN_JOBS.txt"
steps_of() {
  case "$1" in
    job_ts) echo "ts";; job_ts_freq_irc) echo "ts_freq irc";; job_r_irc) echo "r_irc";; job_r_irc_freq) echo "r_irc_freq";;
    job_p_irc) echo "p_irc";; job_p_irc_freq) echo "p_irc_freq";; job_r0) echo "r0";; job_r0_freq) echo "r0_freq";; *) echo "";;
  esac
}
nre=0; nbad=0
for d in $FOLDERS; do
  [ -d "$SD/$d" ] || stop "missing run folder $d"
  [ -f "$SD/$d/a4_rerun/SUBMITTED_A4" ] || stop "$d has no a4_rerun/SUBMITTED_A4"
  while read -r job id rest; do
    [ -n "${id:-}" ] || continue
    nre=$((nre+1)); o="$SD/$d/$job.pbs.out"
    if [ ! -f "$o" ]; then st="NO job output"; w="-"; nbad=$((nbad+1))
    elif grep -q "PBS: job killed" "$o"; then st="killed by PBS"; w="-"
    elif grep -q "end_job=" "$o"; then st="ended"; w=$(grep -m1 "^pbs_resources_used.walltime" "$o" | awk '{print $3}'); w=${w:--}
    else st="job output WITHOUT its last line"; w="-"; nbad=$((nbad+1)); fi
    r=""
    for s in $(steps_of "$job"); do
      if [ -f "$SD/$d/$s/STAGE_RESULT.txt" ]; then v=$(grep -m1 "^status=" "$SD/$d/$s/STAGE_RESULT.txt" | cut -d= -f2); r="$r $s=${v:-?}"; else r="$r $s=no-record"; fi
    done
    echo "$d	$job	$id	$st	$w	${r# }" >> "$W/RERUN_JOBS.txt"
  done < "$SD/$d/a4_rerun/SUBMITTED_A4"
done
echo "   re-run jobs: $nre; without a job output or without its last line: $nbad"
[ "$nre" = 13 ] || stop "expected 13 re-run jobs in the three a4_rerun/SUBMITTED_A4 files, found $nre"
[ "$nbad" = 0 ] || stop "a re-run job has no complete job output: the collection must first write LEFT_QUEUE.txt (A4.3). See work/RERUN_JOBS.txt"
echo "   every re-run job ended with its last line: no LEFT_QUEUE.txt is written (A4.3, A4.7)"

# the encoding: ORCA's outputs hold two author names with non-ASCII letters, and sp_thermo.py opens its files with the
# session's encoding, so the session must read UTF-8
enc_of() { python3 -c 'import locale; print(locale.getpreferredencoding(False))' 2>/dev/null | tr 'A-Z' 'a-z'; }
LOCALE_USED="the session's own locale"; e=$(enc_of)
if [ "$e" != "utf-8" ] && [ "$e" != "utf8" ]; then
  for c in en_US.UTF-8 en_US.utf8 C.UTF-8 C.utf8 en_ZA.UTF-8 en_GB.UTF-8; do
    e=$(LC_ALL=$c enc_of 2>/dev/null)
    if [ "$e" = "utf-8" ] || [ "$e" = "utf8" ]; then export LC_ALL=$c; LOCALE_USED="set here: LC_ALL=$c"; break; fi
  done
fi
e=$(enc_of)
echo "   Python's encoding for the files it opens: $e ($LOCALE_USED)"
if [ "$e" != "utf-8" ] && [ "$e" != "utf8" ]; then stop "no UTF-8 locale was found on hpc1, so sp_thermo.py could not read ORCA's outputs (two author names in them are not ASCII)"; fi

kb=$(df -Pk "$SD" | awk 'NR==2{print $4}')
echo "   disk: $((kb/1000000)) GB free"
[ "$kb" -ge "$NEED_KB" ] || stop "less than $((NEED_KB/1000000)) GB free"

# --------------------------------------------------------------------------------------------------- 2. install
say "2. sp_thermo.py and test_sp_thermo.py placed beside spa_package.py (SP_C1_THERMAL.txt C1.8)"
for f in sp_thermo.py test_sp_thermo.py; do
  if [ ! -e "$SD/$f" ]; then cp "$IN/$f" "$SD/$f" || stop "could not copy $f"; fi
done
chk "$T/sp_thermo.py"      $SHA_TH
chk "$T/test_sp_thermo.py" $SHA_TT

# --------------------------------------------------------------------------------------------------- 3. tests
say "3. the selftests and test_sp_thermo.py under $(python3 --version 2>&1) (A2.9; C1.8)"
python3 "$T/spa_package.py" selftest > "$W/SELFTEST.txt" 2>&1; rc=$?
echo "   spa_package.py selftest: exit $rc; $(tail -n 1 "$W/SELFTEST.txt")"
[ "$rc" = 0 ] || stop "spa_package.py selftest failed (work/SELFTEST.txt)"
python3 "$T/sp_thermo.py" selftest > "$W/SELFTEST_C1.txt" 2>&1; rc=$?
echo "   sp_thermo.py selftest: exit $rc; $(grep -m1 "sp_thermo selftest" "$W/SELFTEST_C1.txt")"
[ "$rc" = 0 ] || stop "sp_thermo.py selftest failed (work/SELFTEST_C1.txt)"
python3 "$T/test_sp_thermo.py" "$T" > "$W/TEST_SP_THERMO.txt" 2>&1; rc=$?
echo "   test_sp_thermo.py: exit $rc; lines ok $(grep -c "^ok\|  ok\| ok$" "$W/TEST_SP_THERMO.txt"), lines FAIL $(grep -c "FAIL" "$W/TEST_SP_THERMO.txt"); $(tail -n 1 "$W/TEST_SP_THERMO.txt")"
[ "$rc" = 0 ] || stop "test_sp_thermo.py failed (work/TEST_SP_THERMO.txt)"

# --------------------------------------------------------------------------------------------------- 4. collection
say "4. the collection: manifest and archive of the three re-run folders (A2.10, A4.7)"
MAN="$W/A4_RERUN_FOLDERS.MANIFEST.sha256"
( cd "$SD" && find $FOLDERS -type f -print0 | sort -z | xargs -0 sha256sum ) > "$MAN" || stop "the manifest could not be made"
( cd "$SD" && find $FOLDERS -type l -printf '%p\t%l\n' | sort ) > "$W/A4_RERUN_FOLDERS.LINKS.tsv" || stop "the list of links could not be made"
nf=$(wc -l < "$MAN"); nl=$(wc -l < "$W/A4_RERUN_FOLDERS.LINKS.tsv")
nf2=$( cd "$SD" && find $FOLDERS -type f | wc -l )
[ "$nf" = "$nf2" ] || stop "the manifest has $nf lines for $nf2 files"
echo "   manifest: $nf files, $nl links"
tar -C "$SD" --hard-dereference -czf "$ST/$ARC" $FOLDERS || stop "tar failed"
ab=$(stat -c %s "$ST/$ARC"); as=$(sha "$ST/$ARC")
echo "name	bytes	sha256	files	links" > "$W/PC_ARCHIVE.tsv"
echo "$ARC	$ab	$as	$nf	$nl" >> "$W/PC_ARCHIVE.tsv"
echo "   archive: $ARC, $((ab/1000000)) MB, sha256 $(echo "$as" | cut -c1-16)..."
# nothing in the three folders may have changed while the archive was made
( cd "$SD" && find $FOLDERS -type f -print0 | sort -z | xargs -0 sha256sum ) | cmp -s - "$MAN" || stop "a file of the three folders changed while the archive was made"
echo "   the three folders are unchanged since the manifest"

# --------------------------------------------------------------------------------------------------- 5. two records
say "5. frame 36665's two ts_freq records side by side (A4.7)"
TWO="$W/TS_FREQ_36665_TWO_RECORDS.txt"
A="$SD/f36665_r8_a1/ts_freq_stop1"; Bn="$SD/f36665_r8_a1/ts_freq"
if [ -f "$A/STAGE_RESULT.txt" ] && [ -f "$Bn/STAGE_RESULT.txt" ]; then
  {
    echo "Frame 36665 (f36665_r8_a1): the two ts_freq records (SP_AMENDMENT4.txt A4.2, A4.7). Reported only."
    echo "The first run's ts_freq passed on 27 October 2026 inside job_ts_freq_irc, whose IRC then stopped (A4.1); the job was"
    echo "re-run whole, so ts_freq was computed again from the same kept TS. The chain uses the new record."
    echo
    echo "--- ts_freq_stop1/STAGE_RESULT.txt (first run), as it is"
    cat "$A/STAGE_RESULT.txt"
    echo
    echo "--- ts_freq/STAGE_RESULT.txt (re-run), as it is"
    cat "$Bn/STAGE_RESULT.txt"
    echo
    echo "--- lines that differ (diff first-run re-run; nothing below this line means the two records are identical)"
    diff "$A/STAGE_RESULT.txt" "$Bn/STAGE_RESULT.txt"
    echo
    echo "--- the files beside the records (sha256, bytes)"
    for f in start.xyz freq.inp freq.hess freq.out; do
      for d in "$A" "$Bn"; do
        if [ -f "$d/$f" ]; then echo "$(sha "$d/$f")  $(stat -c %s "$d/$f")  $(basename "$d")/$f"; else echo "(absent)  $(basename "$d")/$f"; fi
      done
    done
  } > "$TWO" 2>&1
  echo "   written: TS_FREQ_36665_TWO_RECORDS.txt"
else
  stop "one of frame 36665's two ts_freq records is missing"
fi

# --------------------------------------------------------------------------------------------------- 6. reader run 3
mkdir "$OUT" || stop "could not make $OUT"
say "6. reader run 3 (A2.9), with sp_thermo.py (C1.6). From here nothing stops: every output is kept as it is"
touch "$ST/READER_STARTED"
ls -1d "$T"/f*_r8_a1 "$T"/f*_r8_ci_a1 > "$W/FOLDERS.txt"
python3 "$T/spa_report.py" "$T"/f*_r8_a1 "$T"/f*_r8_ci_a1 > "$W/SPA_REPORT_ALL.txt" 2> "$ST/SPA_REPORT_ALL.stderr"; rc_rep=$?
echo "   spa_report.py on $(wc -l < "$W/FOLDERS.txt") folders: exit $rc_rep"
python3 "$T/spa_package.py" "$T" "$BANDS" "$OUTREL/SP_PACKAGE_TABLE.tsv" > "$W/SP_PACKAGE_REPORT.txt" 2> "$ST/SP_PACKAGE_REPORT.stderr"; rc_pkg=$?
echo "   spa_package.py: exit $rc_pkg"
python3 "$T/sp_thermo.py" "$T" "$BANDS" "$OUTREL/SP_C1_TABLE.tsv" --f820 "$F820_TS" "$F820_R" > "$W/SP_C1_REPORT.txt" 2> "$ST/SP_C1_REPORT.stderr"; rc_c1=$?
echo "   sp_thermo.py: exit $rc_c1"

# --------------------------------------------------------------------------------------------------- 7. the record
say "7. the record: $OUTREL"
{
  echo "SP package reader, run 3 (SP_AMENDMENT2.txt A2.9), with C1 (SP_C1_THERMAL.txt), on hpc1"
  echo "date: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "host: $(hostname)"
  echo "python: $(python3 --version 2>&1)"
  echo "encoding of the files Python opens: $e ($LOCALE_USED)"
  echo "queue: qstat answered; package job ids checked $nid, listed 0 (QSTAT.txt)"
  echo "re-run jobs: 13 ended with their last line; no LEFT_QUEUE.txt written (RERUN_JOBS.txt)"
  echo "cwd: ~/system_development"
  echo "commands:"
  echo "  python3 $T/spa_package.py selftest > SELFTEST.txt"
  echo "  python3 $T/sp_thermo.py selftest > SELFTEST_C1.txt"
  echo "  python3 $T/test_sp_thermo.py $T > TEST_SP_THERMO.txt"
  echo "  python3 $T/spa_report.py $T/f*_r8_a1 $T/f*_r8_ci_a1 > SPA_REPORT_ALL.txt        (exit $rc_rep)"
  echo "  python3 $T/spa_package.py $T $BANDS $OUTREL/SP_PACKAGE_TABLE.tsv > SP_PACKAGE_REPORT.txt        (exit $rc_pkg)"
  echo "  python3 $T/sp_thermo.py $T $BANDS $OUTREL/SP_C1_TABLE.tsv --f820 $F820_TS $F820_R > SP_C1_REPORT.txt        (exit $rc_c1)"
  echo "sources (sha256):"
  for f in "$T/spa_package.py" "$T/spa_package_stats.py" "$T/spa_report.py" "$T/spa_stage.py" "$T/sp_thermo.py" "$T/test_sp_thermo.py" "$BANDS" "$F820_TS" "$F820_R"; do echo "  $(sha "$f")  $f"; done
  echo "exit codes: spa_report.py $rc_rep, spa_package.py $rc_pkg, sp_thermo.py $rc_c1"
  echo "archive for the drive: $ARC, $ab bytes, sha256 $as ($nf files, $nl links; A4_RERUN_FOLDERS.MANIFEST.sha256)"
} > "$W/RUN_INFO.txt"
for n in SPA_REPORT_ALL SP_PACKAGE_REPORT SP_C1_REPORT; do          # what a program wrote to stderr is kept, if anything
  if [ -s "$ST/$n.stderr" ]; then cp "$ST/$n.stderr" "$W/$n.stderr.txt"; echo "   $n wrote to stderr: kept as $n.stderr.txt"; fi
done
cp "$W"/* "$OUT"/ || echo "   copying the work files into the record failed"
( cd "$OUT" && sha256sum * > "$ST/SHA256SUMS.tmp" && mv "$ST/SHA256SUMS.tmp" SHA256SUMS )
echo "   files in the record: $(ls -1 "$OUT" | wc -l)"
echo "   exit codes: spa_report.py $rc_rep, spa_package.py $rc_pkg, sp_thermo.py $rc_c1"
touch "$ST/DONE"
echo "SP_R3_REMOTE_DONE $OUTREL"
