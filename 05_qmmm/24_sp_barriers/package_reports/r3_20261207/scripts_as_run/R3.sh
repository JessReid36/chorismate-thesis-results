#!/usr/bin/env bash
# R3 (run on the PC, with the drive plugged in): the collection of the three re-run folders and the package reader's
# third run. SP_AMENDMENT4.txt A4.7; SP_AMENDMENT2.txt A2.9, A2.10; SP_C1_THERMAL.txt C1.6, C1.8.
#
#   PC 0  checks on the PC: this bundle, the results repository, the drive, and that hpc1 answers.
#   PC 1  copies three files to hpc1 (staging/r3_in/) and starts remote/sp_r3_remote.sh there. That part runs by itself
#         on hpc1: checks, sp_thermo.py put beside the reader, the tests, the archive of the three folders, frame
#         36665's two ts_freq records, reader run 3 with sp_thermo.py, and the record package_reports/r3_20261207/.
#   PC 2  shows hpc1's progress until it has ended.
#   PC 3  fetches the record, downloads the archive to the drive, and checks every file in it against hpc1's sha256.
#   PC 4  puts the record in the results repository and commits it, whatever it shows. Only then are the verdict lines
#         printed. Nothing is pushed.
#
# It can be run again at any point: it sees how far things are and carries on from there. If it stops, send Claude the
# whole output and run nothing else until Claude has read it. It deletes nothing, on the PC, the drive or hpc1.
#
# Second bundle (cs_sp_r3b_20261207). The first bundle's R3.sh opened a new login to hpc1 for every step; on 7 December
# at 09:29 its seventh login in a few seconds timed out, before anything had been started on hpc1. This one opens ONE
# connection and keeps it for the whole block (ssh's ControlMaster), tries a failed login again by itself, and asks
# hpc1 for its progress every 30 s instead of every 10 s. Nothing that runs on hpc1 is changed: remote/ is the same.
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RES="${RES:-$HOME/Desktop/chorismate-thesis-results}"
HOST="${R3_HOST:-18660916@hpc}"
SSH="${R3_SSH:-ssh}"; SCP="${R3_SCP:-scp}"
MEDIA="${R3_MEDIA:-/media/jess}"
POLL="${R3_POLL:-30}"
RETRY="${R3_RETRY:-20}"
CM="$HOME/.ssh/cm-r3-%C"
SO=(-o ConnectTimeout=20 -o ControlMaster=auto -o "ControlPath=$CM" -o ControlPersist=15m -o ServerAliveInterval=15 -o ServerAliveCountMax=4)
FIRST="${R3_FIRST:-$HOME/Downloads/cs_sp_r3_20261207}"
RH=/home/18660916/system_development
T=05_qmmm/24_sp_barriers
INREL=$T/staging/r3_in
STREL=$T/staging/r3_20261207
OUTREL=$T/package_reports/r3_20261207
SHA_TH=98070c3b4533389360ec0307e98dc2a2b53c9b13d33f8add09229234c87f49f0
SHA_TT=5af968faed70e826f1f05b69703a4595f9c4423a50684e8849775e5f777eebc4
SUBJECT="[retained-final] SP package reader, run 3"
PRN="$B/R3_PRINTOUT.txt"
exec > >(tee -a "$PRN") 2>&1
closecm() { "$SSH" -o "ControlPath=$CM" -O exit "$HOST" > /dev/null 2>&1 || true; }
openmaster() {                                             # the one connection, in the background, closed when this script ends
  if "$SSH" -o "ControlPath=$CM" -O check "$HOST" > /dev/null 2>&1; then return 0; fi
  "$SSH" "${SO[@]}" -fN "$HOST" > /dev/null 2>&1 < /dev/null || true
}
trap closecm EXIT
die() { echo; echo "R3 STOPPED: $*"; echo "Send Claude everything above. Run nothing else until Claude has read it."; closecm; sleep 1; exit 1; }
say() { echo "== $*"; }
rsh1() { "$SSH" "${SO[@]}" "$HOST" "$@"; }                 # one try
rsh() {                                                    # a login that fails (ssh's exit 255) is tried again, 4 times in all
  local k rc
  for k in 1 2 3 4; do
    rc=0; "$SSH" "${SO[@]}" "$HOST" "$@" || rc=$?
    if [ "$rc" != 255 ]; then return "$rc"; fi
    if [ "$k" -lt 4 ]; then echo "   (hpc1 did not answer; trying again in $RETRY s, try $((k+1)) of 4)" >&2; sleep "$RETRY"; fi
  done
  return 255
}
rcp() {                                                    # a copy that fails is tried again, 3 times in all
  local k
  for k in 1 2 3; do
    if "$SCP" "${SO[@]}" "$@"; then return 0; fi
    if [ "$k" -lt 3 ]; then echo "   (the copy failed; trying again in $RETRY s, try $((k+1)) of 3)" >&2; sleep "$RETRY"; fi
  done
  return 1
}

echo
say "R3, $(date '+%Y-%m-%d %H:%M:%S')"

# ------------------------------------------------------------------------------------------------ PC 0. checks
say "PC 0. checks"
( cd "$B" && sha256sum -c --quiet MANIFEST.sha256 ) || die "a file of this bundle differs from MANIFEST.sha256: download and unpack the bundle again"
[ -d "$RES/.git" ] || die "$RES is not a git repository"
if git -C "$RES" cat-file -e "HEAD:$OUTREL/SP_PACKAGE_REPORT.txt" 2>/dev/null; then
  echo "   the record is committed already: $(git -C "$RES" log -1 --format='%h %s' -- "$OUTREL" | cut -c1-110)"
  echo "== R3 DONE EARLIER. If it has not been pushed yet, push it with the push line."
  sleep 1; exit 0
fi
[ "$(git -C "$RES" rev-parse --abbrev-ref HEAD)" = main ] || die "$RES is not on main"
[ -z "$(git -C "$RES" status --porcelain --untracked-files=all)" ] || die "$RES has uncommitted or untracked files"
git -C "$RES" fetch -q origin main || die "git fetch failed (is the network up?)"
[ "$(git -C "$RES" rev-parse HEAD)" = "$(git -C "$RES" rev-parse origin/main)" ] || die "$RES is not level with GitHub"
[ ! -e "$RES/$OUTREL" ] || die "$RES/$OUTREL exists already"
grep -q "$SHA_TH" "$RES/$T/SP_C1_THERMAL.txt" && grep -q "$SHA_TT" "$RES/$T/SP_C1_THERMAL.txt" || die "SP_C1_THERMAL.txt in the repository does not name this bundle's sp_thermo.py and test_sp_thermo.py"
[ "$(sha256sum "$B/remote/sp_thermo.py" | cut -d' ' -f1)" = "$SHA_TH" ] || die "sp_thermo.py in the bundle is not the committed one"
[ "$(sha256sum "$B/remote/test_sp_thermo.py" | cut -d' ' -f1)" = "$SHA_TT" ] || die "test_sp_thermo.py in the bundle is not the committed one"
python3 -c 'import tarfile, hashlib' || die "python3 is needed on the PC"
echo "   bundle intact; results repository on main, clean and level with GitHub ($(git -C "$RES" rev-parse --short=8 HEAD))"
found=()
for a in "$MEDIA"/*/chorismate-hpc-archive; do if [ -d "$a/full_copy_20261127" ]; then found+=("$a"); fi; done
[ "${#found[@]}" -eq 1 ] || die "expected exactly one drive under $MEDIA holding chorismate-hpc-archive/full_copy_20261127, found ${#found[@]}. Is the drive plugged in?"
DRV="${found[0]}"; TARGET="$DRV/05_qmmm/24_sp_barriers/a4_rerun_20261207"
[ -w "$DRV" ] || die "$DRV is not writable"
kb=$(df -Pk "$DRV" | awk 'NR==2{print $4}')
[ "$kb" -ge "${R3_DRIVE_KB:-10000000}" ] || die "less than 10 GB free on the drive"
echo "   drive: $DRV ($((kb/1000000)) GB free); the archive goes to 05_qmmm/24_sp_barriers/a4_rerun_20261207/"
[ -d "$HOME/.ssh" ] || die "$HOME/.ssh not found"
openmaster
rsh "echo hpc1 answers" > /dev/null || die "hpc1 did not answer after four tries. Nothing was done. Try again later"
rc=0; rsh "qstat -u 18660916 > /dev/null 2>&1" || rc=$?
[ "$rc" != 255 ] || die "hpc1 stopped answering. Nothing was done. Try again later"
[ "$rc" = 0 ] || die "hpc1 answers, but its scheduler (qstat) does not. Nothing was done. Try again later"
echo "   hpc1 answers, and so does its scheduler (one connection is opened and kept for the whole block)"

# ------------------------------------------------------------------------------------------------ PC 1. start on hpc1
STATE_CMD="if [ -f $RH/$STREL/DONE ]; then echo DONE; elif [ -f $RH/$STREL/STOPPED ]; then echo STOPPED; elif [ -d $RH/$STREL ]; then if [ -f $RH/$STREL/PID ] && kill -0 \$(cat $RH/$STREL/PID) 2>/dev/null; then echo RUNNING; else echo DIED; fi; else echo NONE; fi"
st=$(rsh "$STATE_CMD") || die "hpc1 did not answer"
say "PC 1. the hpc1 part: $st"
if [ "$st" = NONE ]; then
  rc=0; rsh "[ ! -e $RH/$OUTREL ]" || rc=$?
  [ "$rc" != 255 ] || die "hpc1 did not answer. Nothing was started; this block can be run again"
  [ "$rc" = 0 ] || die "$OUTREL exists on hpc1 although the hpc1 part has not run"
  rsh "mkdir -p $RH/$INREL" || die "could not make $INREL on hpc1 (or hpc1 did not answer). Nothing was started; this block can be run again"
  rcp -q "$B/remote/sp_r3_remote.sh" "$B/remote/sp_thermo.py" "$B/remote/test_sp_thermo.py" "$HOST:$RH/$INREL/" || die "copying the three files to hpc1 failed. Nothing was started; this block can be run again"
  rs=$(rsh "cd $RH && sha256sum $INREL/sp_r3_remote.sh | cut -d' ' -f1") || die "hpc1 did not answer. Nothing was started; this block can be run again"
  [ "$rs" = "$(sha256sum "$B/remote/sp_r3_remote.sh" | cut -d' ' -f1)" ] || die "sp_r3_remote.sh on hpc1 differs from the bundle's. Nothing was started; this block can be run again"
  rsh1 "cd $RH && ( nohup bash $INREL/sp_r3_remote.sh > $INREL/START_LOG.txt 2>&1 < /dev/null & ) ; sleep 3; echo started" > /dev/null || die "starting the hpc1 part failed. Run this block again: it will see how far hpc1 got"
  st=$(rsh "$STATE_CMD") || die "hpc1 did not answer just after the start. Run this block again: it will see how far hpc1 got"
  if [ "$st" = NONE ]; then rsh "cat $RH/$INREL/START_LOG.txt" || true; die "the hpc1 part did not start (its message is above)"; fi
  echo "   started on hpc1; it runs there by itself from here"
fi

# ------------------------------------------------------------------------------------------------ PC 2. wait
say "PC 2. hpc1's progress (it carries on by itself even if this window or the connection is lost)"
seen=0; fails=0; t0=$SECONDS
while :; do
  if out=$(rsh1 "sed 's/^/__LOG__ /' $RH/$STREL/REMOTE_LOG.txt 2>/dev/null | tail -n +$((seen+1)); echo __STATE__ \$($STATE_CMD)" 2>/dev/null); then
    fails=0
    new=$(printf '%s\n' "$out" | sed -n 's/^__LOG__ //p')
    k=$(printf '%s\n' "$out" | grep -c '^__LOG__ ' || true)
    if [ "$k" -gt 0 ]; then printf '%s\n' "$new" | sed 's/^/   hpc1: /'; seen=$((seen+k)); fi
    st=$(printf '%s\n' "$out" | sed -n 's/^__STATE__ //p' | tail -n 1)
    case "$st" in
      DONE) break ;;
      STOPPED) die "the hpc1 part stopped at a check, before the reader ran (the reason is in the last hpc1 line above)" ;;
      DIED) die "the hpc1 part is no longer running on hpc1 and did not finish" ;;
    esac
  else
    fails=$((fails+1))
    if [ "$fails" -ge 20 ]; then die "hpc1 has not answered for about $((fails*(POLL+20)/60)) minutes. The hpc1 part carries on by itself. Run this block again later: it picks up where things are"; fi
  fi
  if [ $((SECONDS-t0)) -gt 5400 ]; then die "still running after 90 minutes. Run this block again later: it picks up where things are"; fi
  sleep "$POLL"
done
echo "   the hpc1 part has ended"

# ------------------------------------------------------------------------------------------------ PC 3. fetch, drive
say "PC 3. the record fetched; the archive to the drive, checked file by file"
F="$B/fetch_$(date '+%Y%m%d_%H%M%S')"
mkdir "$F" || die "could not make $F"
rcp -q "$HOST:$RH/$OUTREL/*" "$F/" || die "fetching the record from hpc1 failed. Run this block again"
rcp -q "$HOST:$RH/$STREL/REMOTE_LOG.txt" "$F/REMOTE_LOG.txt" || die "fetching hpc1's log failed. Run this block again"
( cd "$F" && sha256sum -c --quiet SHA256SUMS ) || die "the fetched record does not match its SHA256SUMS. Run this block again"
echo "   record: $(ls -1 "$F" | wc -l) files, all matching hpc1's sha256"
ARC=$(awk -F'\t' 'NR==2{print $1}' "$F/PC_ARCHIVE.tsv"); ABYTES=$(awk -F'\t' 'NR==2{print $2}' "$F/PC_ARCHIVE.tsv"); ASHA=$(awk -F'\t' 'NR==2{print $3}' "$F/PC_ARCHIVE.tsv")
[ -n "$ARC" ] && [ -n "$ASHA" ] || die "PC_ARCHIVE.tsv could not be read"
mkdir -p "$TARGET" || die "could not make $TARGET on the drive"
if [ -f "$TARGET/$ARC" ] && [ "$(sha256sum "$TARGET/$ARC" | cut -d' ' -f1)" = "$ASHA" ]; then
  echo "   the archive is on the drive already, with hpc1's sha256"
else
  [ ! -e "$TARGET/$ARC" ] || die "$TARGET/$ARC exists but is not the archive hpc1 made"
  echo "   downloading $ARC ($((ABYTES/1000000)) MB) to the drive. This can take several minutes and prints nothing while it copies ..."
  rcp -q "$HOST:$RH/$STREL/$ARC" "$TARGET/$ARC.part" || die "the download failed. Run this block again: it starts the download again"
  [ "$(sha256sum "$TARGET/$ARC.part" | cut -d' ' -f1)" = "$ASHA" ] || die "the downloaded archive does not match hpc1's sha256. Run this block again: it starts the download again"
  mv "$TARGET/$ARC.part" "$TARGET/$ARC"
  echo "   downloaded; sha256 equals hpc1's"
fi
VER=$(python3 "$B/tools/verify_tar.py" "$TARGET/$ARC" "$F/A4_RERUN_FOLDERS.MANIFEST.sha256" "$F/A4_RERUN_FOLDERS.LINKS.tsv") || { echo "$VER"; die "the archive on the drive does not hold what hpc1's manifest lists"; }
echo "   $VER"
for f in A4_RERUN_FOLDERS.MANIFEST.sha256 A4_RERUN_FOLDERS.LINKS.tsv PC_ARCHIVE.tsv; do
  if [ ! -e "$TARGET/$f" ]; then cp "$F/$f" "$TARGET/$f"; fi
  cmp -s "$F/$f" "$TARGET/$f" || die "$TARGET/$f differs from the fetched one"
done
echo "   manifest, list of links and PC_ARCHIVE.tsv are beside it on the drive"

# ------------------------------------------------------------------------------------------------ PC 4. commit
say "PC 4. the record into the results repository, committed whatever it shows"
[ -z "$(git -C "$RES" status --porcelain --untracked-files=all)" ] || die "$RES has uncommitted or untracked files"
[ ! -e "$RES/$OUTREL" ] || die "$RES/$OUTREL exists already"
mkdir -p "$RES/$OUTREL/scripts_as_run"
cp "$F"/* "$RES/$OUTREL/"
cp "$B/README_r3.md" "$RES/$OUTREL/README.md"
cp "$B/blocks/R3.sh" "$B/remote/sp_r3_remote.sh" "$B/tools/verify_tar.py" "$RES/$OUTREL/scripts_as_run/"
{
  echo "The three re-run folders on the external drive (chorismate-hpc-archive), written by R3.sh on $(date '+%Y-%m-%d %H:%M:%S')"
  echo "path on the drive: 05_qmmm/24_sp_barriers/a4_rerun_20261207/$ARC"
  echo "bytes: $(stat -c %s "$TARGET/$ARC")"
  echo "sha256: $(sha256sum "$TARGET/$ARC" | cut -d' ' -f1)   (equal to hpc1's, PC_ARCHIVE.tsv)"
  echo "check of its contents against A4_RERUN_FOLDERS.MANIFEST.sha256 and A4_RERUN_FOLDERS.LINKS.tsv: $VER"
  echo "The archive also stays on hpc1, in $STREL/. Nothing was deleted anywhere."
} > "$RES/$OUTREL/DRIVE_COPY.txt"
if [ -f "$FIRST/R3_PRINTOUT.txt" ]; then cp "$FIRST/R3_PRINTOUT.txt" "$RES/$OUTREL/R3_PRINTOUT_first_bundle.txt"; fi
sleep 1; cp "$PRN" "$RES/$OUTREL/R3_PRINTOUT.txt"
git -C "$RES" add -- "$OUTREL"
bad=$(git -C "$RES" diff --cached --name-only | grep -v "^$OUTREL/" || true)
[ -z "$bad" ] || die "something outside $OUTREL is staged: $bad"
git -C "$RES" commit -q -F "$B/MSG_R3.txt" || die "git commit failed"
[ -z "$(git -C "$RES" status --porcelain --untracked-files=all)" ] || die "the repository is not clean after the commit"
echo "   committed $(git -C "$RES" rev-parse --short=8 HEAD): $(git -C "$RES" log -1 --format=%s | cut -c1-120)"
echo "   $(git -C "$RES" show --stat --format= HEAD | tail -n 1 | sed 's/^ *//')"

say "the verdict lines, as committed (SP_PACKAGE_REPORT.txt)"
R="$RES/$OUTREL/SP_PACKAGE_REPORT.txt"
if [ -s "$R" ]; then
  grep -E "^ATTRITION|^  rule:|^  selectivity check" "$R" | cut -c1-230 | sed 's/^/   /' || true
  awk '/^SURROUNDINGS CHECK/{f=1;next} /^=====/{f=0} f' "$R" | cut -c1-150 | sed 's/^/   /' || true
  grep -E "^THE PHASE 1 BARRIER|^RESULT|^PROBLEM|records against outputs" "$R" | cut -c1-400 | sed 's/^/   /' || true
else
  echo "   SP_PACKAGE_REPORT.txt is empty or missing: see RUN_INFO.txt for the exit codes"
fi
say "and of the thermal step (SP_C1_REPORT.txt)"
C="$RES/$OUTREL/SP_C1_REPORT.txt"
if [ -s "$C" ]; then
  grep -E -A1 "dH#_sp = B_sp \+ dH_sp, primary" "$C" | cut -c1-230 | sed 's/^/   /' || true
  grep -E "complete frames without a C1 value|^FRAME 820|^RESULT|^PROBLEM|records against outputs" "$C" | cut -c1-330 | sed 's/^/   /' || true
else
  echo "   SP_C1_REPORT.txt is empty or missing: see RUN_INFO.txt for the exit codes"
fi
grep "^exit codes" "$RES/$OUTREL/RUN_INFO.txt" | sed 's/^/   /' || true
echo
echo "== R3 DONE. Committed, not pushed. Send Claude this output, then push with the push line."
closecm
sleep 1
