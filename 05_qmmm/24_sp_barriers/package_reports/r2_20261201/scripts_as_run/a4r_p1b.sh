#!/usr/bin/env bash
# A4R · P1b (run on the PC). Resumes part 1 (SP_AMENDMENT4.txt A4.6), whose run at 19:36 on 1 December got through
# steps 1-3 on hpc1 and stopped in step 4 on GENERATOR_LOG.txt's run-list line. In order:
#   1. commit the corrected SP_AMENDMENT4_ERRATUM1.txt (the first version is local commit fbe72762, never pushed);
#   2. on hpc1, keep the first script as staging/a4r_20261201/a4r_v1.py and put the corrected a4r.py in its place;
#   3. run a4r.py p1b on hpc1. It checks what steps 1-3 left, repeats step 1's queue, folder and disk checks, compares
#      the generation (only the run-list line of the generator logs may differ), and writes the record;
#   4. fetch package_reports/r2_20261201/, add both printouts and the scripts as run, check it, and commit it.
# It renames nothing, submits nothing, and pushes nothing. If it stops, send Claude the whole output.
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RES="${RES:-$HOME/Desktop/chorismate-thesis-results}"
CODE="${CODE:-$HOME/Desktop/chorismate-thesis-code}"
RUN1="${RUN1:-$HOME/Downloads/a4r/A4R_P1_PRINTOUT.txt}"        # the 19:36 run's printout, as part 1 wrote it
SSH="${SSH:-ssh}"; SCP="${SCP:-scp}"; HOST="${HOST:-hpc}"
T=05_qmmm/24_sp_barriers
STG=system_development/$T/staging/a4r_20261201
OUTREL=$T/package_reports/r2_20261201
V1=663f2f3f1ad39c8263304433b5f18f472f50ae0853078fbe72fef8d079b5c510      # a4r.py as staged by part 1
E1=99de94c6d4c636cfbbf192c429208c91c61e9f0f55cb5d36e3127464084590e4      # the erratum as committed in fbe72762
die() { echo "STOP: $*" >&2; exit 1; }
say() { echo "== $*"; }
sha() { sha256sum < "$1" | cut -c1-64; }

say "PC 0. checks"
( cd "$B" && sha256sum -c --quiet MANIFEST.sha256 ) || die "a bundle file differs from MANIFEST.sha256: download the bundle again"
[ "$(sha "$B/scripts_as_run/a4r_v1.py")" = "$V1" ] || die "internal: the bundle's a4r_v1.py is not the staged first script"
NEWPY=$(sha "$B/a4r.py")
[ -d "$RES/.git" ] || die "$RES is not a git repository"
[ "$(git -C "$RES" rev-parse --abbrev-ref HEAD)" = main ] || die "$RES is not on main"
[ -z "$(git -C "$RES" status --porcelain)" ] || die "$RES has uncommitted changes; settle them first"
git -C "$RES" fetch -q origin main || die "git fetch failed"
[ "$(git -C "$RES" rev-parse --short=7 origin/main)" = "${EXP_ORIGIN:-2affe50}" ] || die "GitHub's main is not 2affe50 any more: tell Claude"
[ "$(git -C "$RES" rev-parse --short=8 HEAD)" = "${EXP_HEAD:-fbe72762}" ] || die "local main is not the erratum commit fbe72762: tell Claude"
[ "$(git -C "$RES" rev-parse HEAD^)" = "$(git -C "$RES" rev-parse origin/main)" ] || die "fbe72762 does not sit directly on GitHub's main: tell Claude"
[ "$(sha "$RES/$T/SP_AMENDMENT4_ERRATUM1.txt")" = "$E1" ] || die "the committed erratum is not the first version"
[ ! -e "$RES/$OUTREL" ] || die "$RES/$OUTREL exists already: tell Claude"
[ -d "$CODE/.git" ] && [ -z "$(git -C "$CODE" status --porcelain)" ] || die "$CODE is not a clean git repository"
[ -f "$RUN1" ] || die "the first run's printout is not at $RUN1 (give its path as RUN1=...)"
head -n 1 "$RUN1" | grep -q "^a4r.py p1 (SP_AMENDMENT4.txt A4.6 steps 1-4) on hpc1.hpc, 2026-12-01 19:36:37" || die "$RUN1 is not the 19:36 run's printout"
grep -q "^STOP: f36665_r8_a1/GENERATOR_LOG.txt on hpc1 differs from the generation" "$RUN1" || die "$RUN1 does not end in the expected stop"
[ "$("$SSH" "$HOST" "sha256sum < $STG/a4r.py" | cut -c1-64)" = "$V1" ] || die "hpc1: the staged a4r.py is not part 1's (or hpc1 cannot be reached): tell Claude"
"$SSH" "$HOST" "test ! -e $STG/a4r_v1.py" || die "hpc1: $STG/a4r_v1.py exists already: tell Claude"
echo "   bundle, repos, the first run's printout and hpc1: ok"

say "PC 1. commit the corrected erratum (before anything on hpc1 changes)"
cp "$B/results/$T/SP_AMENDMENT4_ERRATUM1.txt" "$RES/$T/SP_AMENDMENT4_ERRATUM1.txt"
git -C "$RES" add -- "$T/SP_AMENDMENT4_ERRATUM1.txt"
[ "$(git -C "$RES" diff --cached --name-only)" = "$T/SP_AMENDMENT4_ERRATUM1.txt" ] || die "internal: unexpected staged files"
git -C "$RES" commit -q -F "$B/MSG_ERRATUM_FIX.txt"
EH=$(git -C "$RES" rev-parse --short=8 HEAD)
echo "   committed $EH: $(git -C "$RES" log -1 --format=%s)"

say "PC 2. the corrected a4r.py onto hpc1 (the first one kept as a4r_v1.py)"
"$SSH" "$HOST" "cp -p $STG/a4r.py $STG/a4r_v1.py" || die "could not keep the first script on hpc1"
[ "$("$SSH" "$HOST" "sha256sum < $STG/a4r_v1.py" | cut -c1-64)" = "$V1" ] || die "hpc1: a4r_v1.py is not the first script"
"$SCP" -q "$B/a4r.py" "$HOST:$STG/a4r.py.part" || die "copying a4r.py to hpc1 failed (run this again)"
[ "$("$SSH" "$HOST" "sha256sum < $STG/a4r.py.part" | cut -c1-64)" = "$NEWPY" ] || die "a4r.py arrived on hpc1 damaged (run this again)"
"$SSH" "$HOST" "mv $STG/a4r.py.part $STG/a4r.py" || die "could not put a4r.py in place"
echo "   a4r.py ${NEWPY:0:8} in place; a4r_v1.py ${V1:0:8} kept"

say "PC 3. a4r.py p1b on hpc1 (a minute or two)"
set +e
"$SSH" "$HOST" "cd ~/system_development && python3 $T/staging/a4r_20261201/a4r.py p1b" 2>&1 | tee "$B/A4R_P1B_PRINTOUT.txt"
set -e
tail -n 1 "$B/A4R_P1B_PRINTOUT.txt" | grep -q "^A4R_P1_DONE " || die "the hpc1 part did not finish (above). The corrected erratum is committed as $EH. Send Claude the whole output"

say "PC 4. fetch, check, commit"
mkdir -p "$RES/$OUTREL"
"$SCP" -q "$HOST:system_development/$OUTREL/*" "$RES/$OUTREL/" || die "copying from hpc1 failed; remove $RES/$OUTREL and tell Claude"
( cd "$RES/$OUTREL" && sha256sum -c --quiet SHA256SUMS ) || die "the fetched files do not match their SHA256SUMS; remove $RES/$OUTREL and tell Claude"
cp "$B/README_R2.md" "$RES/$OUTREL/README.md"
cp "$RUN1" "$RES/$OUTREL/A4R_P1_PRINTOUT_run1.txt"
cp "$B/A4R_P1B_PRINTOUT.txt" "$RES/$OUTREL/A4R_P1B_PRINTOUT.txt"
mkdir -p "$RES/$OUTREL/scripts_as_run"
cp "$B/scripts_as_run/a4r_v1.py" "$B/scripts_as_run/a4r_p1.sh" "$B/a4r.py" "$B/a4r_p1b.sh" "$B/a4r_p2.sh" "$RES/$OUTREL/scripts_as_run/"
git -C "$RES" add -- "$OUTREL"
bad=$(git -C "$RES" diff --cached --name-only | grep -v "^$OUTREL/" || true)
[ -z "$bad" ] || die "something outside $OUTREL is staged: $bad"
git -C "$RES" commit -q -F "$B/MSG_R2.txt"
RH=$(git -C "$RES" rev-parse --short=8 HEAD)
echo "   committed $RH: $(git -C "$RES" log -1 --format=%s)"
say "DONE. results: erratum fbe72762, its correction $EH, reader run 2 and the A4.6 steps 1-4 record $RH. Nothing renamed or submitted; nothing pushed."
echo "   Push with block A4R · P1c (three commits), then tell Claude: the record is read before part 2 renames anything."
