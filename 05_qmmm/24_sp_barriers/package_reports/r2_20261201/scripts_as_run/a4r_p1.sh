#!/usr/bin/env bash
# A4R · P1 (run on the PC). SP_AMENDMENT4.txt A4.6 steps 1-4. In order:
#   1. commit SP_AMENDMENT4_ERRATUM1.txt (results), before anything on hpc1 changes;
#   2. stage the hpc1 files in 24_sp_barriers/staging/a4r_20261201;
#   3. run a4r.py p1 on hpc1. Its checks write nothing. After them it writes LEFT_QUEUE.txt in the three run folders,
#      puts the amended spa_package.py in place (the committed one kept as superseded_a4/), runs reader run 2, and
#      makes and compares a fresh generation;
#   4. fetch package_reports/r2_20261201/, check it, and commit it.
# It renames nothing, submits nothing, and pushes nothing. If it stops, send Claude the whole output.
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RES="${RES:-$HOME/Desktop/chorismate-thesis-results}"
CODE="${CODE:-$HOME/Desktop/chorismate-thesis-code}"
SSH="${SSH:-ssh}"; SCP="${SCP:-scp}"; HOST="${HOST:-hpc}"
T=05_qmmm/24_sp_barriers
STG=system_development/$T/staging/a4r_20261201
OUTREL=$T/package_reports/r2_20261201
die() { echo "STOP: $*" >&2; exit 1; }
say() { echo "== $*"; }
sha() { sha256sum < "$1" | cut -c1-64; }

say "PC 0. checks"
( cd "$B" && sha256sum -c --quiet MANIFEST.sha256 ) || die "a bundle file differs from MANIFEST.sha256: download the bundle again"
for t in git ssh scp sha256sum; do command -v "$t" > /dev/null || die "$t is needed on the PC"; done
check_repo() {
  local d="$1" br="$2"
  [ -d "$d/.git" ] || die "$d is not a git repository"
  [ "$(git -C "$d" rev-parse --abbrev-ref HEAD)" = "$br" ] || die "$d is not on $br"
  [ -z "$(git -C "$d" status --porcelain)" ] || die "$d has uncommitted changes; settle them first"
  git -C "$d" fetch -q origin "$br" || die "git fetch failed in $d"
  [ "$(git -C "$d" rev-parse HEAD)" = "$(git -C "$d" rev-parse "origin/$br")" ] || die "$d is not level with GitHub; pull or push first"
  echo "   $d: $br at $(git -C "$d" rev-parse --short=8 HEAD), clean, level with GitHub"
}
check_repo "$RES" main
check_repo "$CODE" tier1-realism
[ "$(sha "$RES/$T/SP_AMENDMENT4.txt")" = 740eeb07e5100b7fe842d90ee31a89b042e767f342d52f622d153b0dcb9658c4 ] || die "SP_AMENDMENT4.txt in the repo is not the committed 740eeb07"
[ "$(sha "$CODE/phase1_system_dev/spa_package.py")" = "$(sha "$B/hpc/spa_package.py")" ] || die "the bundle's spa_package.py is not the code repo's"
[ "$(sha "$B/hpc/spa_package.py")" = 498a2142fbd077be988a749a70224dbb8518ce73929e3d84cdd27d5f00b5b132 ] || die "the bundle's spa_package.py is not 498a2142"
[ "$(sha "$CODE/phase1_system_dev/test_spa_package_a4.py")" = "$(sha "$B/hpc/test_spa_package_a4.py")" ] || die "the bundle's test is not the code repo's"
[ "$(sha "$RES/$T/package_inputs_x83/expected_package.sha256")" = "$(sha "$B/hpc/expected_package.sha256")" ] || die "expected_package.sha256 differs from the repo's"
for f in SP_PACKAGE_REPORT.txt SP_PACKAGE_TABLE.tsv; do
  [ "$(sha "$RES/$T/package_reports/r1_20261201/$f")" = "$(sha "$B/hpc/r1/$f")" ] || die "the bundle's r1/$f is not the committed one"
done
for d in f20000_r8_a1 f36665_r8_a1 f50892_r8_a1; do
  for f in "$B/hpc/committed/$d"/*; do
    [ "$(sha "$f")" = "$(sha "$RES/$T/$d/$(basename "$f")")" ] || die "the bundle's committed/$d/$(basename "$f") is not the repo's"
  done
done
[ ! -e "$RES/$T/SP_AMENDMENT4_ERRATUM1.txt" ] || die "SP_AMENDMENT4_ERRATUM1.txt is committed already: this bundle has run; tell Claude"
[ ! -e "$RES/$OUTREL" ] || die "$RES/$OUTREL exists already: this bundle has run; tell Claude"
"$SSH" "$HOST" "test ! -e $STG" || die "hpc1: $STG exists already (or hpc1 cannot be reached): tell Claude"
echo "   bundle, repos and hpc1: ok"

say "PC 1. commit the erratum (before anything on hpc1 changes)"
cp "$B/results/$T/SP_AMENDMENT4_ERRATUM1.txt" "$RES/$T/SP_AMENDMENT4_ERRATUM1.txt"
git -C "$RES" add -- "$T/SP_AMENDMENT4_ERRATUM1.txt"
[ "$(git -C "$RES" diff --cached --name-only)" = "$T/SP_AMENDMENT4_ERRATUM1.txt" ] || die "internal: unexpected staged files"
git -C "$RES" commit -q -F "$B/MSG_ERRATUM.txt"
EH=$(git -C "$RES" rev-parse --short=8 HEAD)
echo "   committed $EH: $(git -C "$RES" log -1 --format=%s)"

say "PC 2. stage the hpc1 files"
"$SSH" "$HOST" "mkdir -p $STG" || die "could not make $STG on hpc1"
"$SCP" -q -r "$B"/hpc/* "$HOST:$STG/" || die "copying to hpc1 failed; tell Claude (the erratum is committed as $EH, nothing else has changed)"
"$SSH" "$HOST" "cd $STG && sha256sum -c --quiet MANIFEST.sha256" || die "the staged files arrived damaged on hpc1; tell Claude"
echo "   staged and checked on hpc1: $STG"

say "PC 3. a4r.py p1 on hpc1 (a few minutes: it hashes files, runs both readers and the generator)"
set +e
"$SSH" "$HOST" "cd ~/system_development && python3 $T/staging/a4r_20261201/a4r.py p1" 2>&1 | tee "$B/A4R_P1_PRINTOUT.txt"
set -e
tail -n 1 "$B/A4R_P1_PRINTOUT.txt" | grep -q "^A4R_P1_DONE " || die "the hpc1 part did not finish (above). The erratum is committed as $EH. Send Claude the whole output"

say "PC 4. fetch, check, commit"
mkdir -p "$RES/$OUTREL"
"$SCP" -q "$HOST:system_development/$OUTREL/*" "$RES/$OUTREL/" || die "copying from hpc1 failed; remove $RES/$OUTREL and tell Claude"
( cd "$RES/$OUTREL" && sha256sum -c --quiet SHA256SUMS ) || die "the fetched files do not match their SHA256SUMS; remove $RES/$OUTREL and tell Claude"
cp "$B/README_R2.md" "$RES/$OUTREL/README.md"
cp "$B/A4R_P1_PRINTOUT.txt" "$RES/$OUTREL/A4R_P1_PRINTOUT.txt"
mkdir -p "$RES/$OUTREL/scripts_as_run"
cp "$B/hpc/a4r.py" "$B/a4r_p1.sh" "$B/a4r_p2.sh" "$RES/$OUTREL/scripts_as_run/"
git -C "$RES" add -- "$OUTREL"
bad=$(git -C "$RES" diff --cached --name-only | grep -v "^$OUTREL/" || true)
[ -z "$bad" ] || die "something outside $OUTREL is staged: $bad"
git -C "$RES" commit -q -F "$B/MSG_R2.txt"
RH=$(git -C "$RES" rev-parse --short=8 HEAD)
echo "   committed $RH: $(git -C "$RES" log -1 --format=%s)"
say "DONE. results: erratum $EH, reader run 2 and the A4.6 steps 1-4 record $RH. Nothing renamed or submitted; nothing pushed."
echo "   Push with block A4R · P1b, then tell Claude: the record is read before part 2 renames anything."
