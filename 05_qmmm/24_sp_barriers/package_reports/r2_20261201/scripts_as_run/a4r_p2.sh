#!/usr/bin/env bash
# A4R · P2 (run on the PC), after part 1's record is committed and pushed. SP_AMENDMENT4.txt A4.6 steps 5-6: a4r.py p2
# on hpc1 checks everything again, then:
#   - renames the stopped jobs' step folders with _stop1;
#   - copies in fresh step folders from part 1's generation;
#   - fills each run folder's a4_rerun/, keeps SUBMITTED as SUBMITTED_stop1, and submits the 13 jobs.
# Then this script fetches package_waves/a4_rerun_20261201/ and commits it. It pushes nothing. If it stops, send Claude
# the whole output, and run nothing again until Claude has read it.
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RES="${RES:-$HOME/Desktop/chorismate-thesis-results}"
SSH="${SSH:-ssh}"; SCP="${SCP:-scp}"; HOST="${HOST:-hpc}"
T=05_qmmm/24_sp_barriers
R2=$T/package_reports/r2_20261201
OUTREL=$T/package_waves/a4_rerun_20261201
die() { echo "STOP: $*" >&2; exit 1; }
say() { echo "== $*"; }

say "PC 0. checks"
( cd "$B" && sha256sum -c --quiet MANIFEST.sha256 ) || die "a bundle file differs from MANIFEST.sha256: download the bundle again"
[ -d "$RES/.git" ] || die "$RES is not a git repository"
[ "$(git -C "$RES" rev-parse --abbrev-ref HEAD)" = main ] || die "$RES is not on main"
[ -z "$(git -C "$RES" status --porcelain)" ] || die "$RES has uncommitted changes; settle them first"
git -C "$RES" fetch -q origin main || die "git fetch failed"
[ "$(git -C "$RES" rev-parse HEAD)" = "$(git -C "$RES" rev-parse origin/main)" ] || die "$RES is not level with GitHub: push part 1's commits (A4R · P1b) first"
git -C "$RES" cat-file -e "HEAD:$R2/A4_P1_RECORD.txt" 2>/dev/null || die "part 1's record ($R2) is not committed"
[ "$(tail -n 1 "$RES/$R2/A4_P1_RECORD.txt")" = "A4R_P1_DONE $R2" ] || die "part 1's record does not end with A4R_P1_DONE"
[ ! -e "$RES/$OUTREL" ] || die "$RES/$OUTREL exists already: part 2 has run; tell Claude"
echo "   results repo level with GitHub; part 1's record committed and complete"

say "PC 1. a4r.py p2 on hpc1"
set +e
"$SSH" "$HOST" "cd ~/system_development && python3 $T/staging/a4r_20261201/a4r.py p2" 2>&1 | tee "$B/A4R_P2_PRINTOUT.txt"
set -e
tail -n 1 "$B/A4R_P2_PRINTOUT.txt" | grep -q "^A4R_P2_DONE " || die "the hpc1 part did not finish (above). Run 'ssh $HOST qstat -u 18660916' and send Claude that and this output; run nothing again"

say "PC 2. fetch, check, commit"
mkdir -p "$RES/$OUTREL"
"$SCP" -q "$HOST:system_development/$OUTREL/*" "$RES/$OUTREL/" || die "copying from hpc1 failed; remove $RES/$OUTREL and tell Claude (the jobs ARE submitted)"
( cd "$RES/$OUTREL" && sha256sum -c --quiet SHA256SUMS ) || die "the fetched files do not match their SHA256SUMS; remove $RES/$OUTREL and tell Claude (the jobs ARE submitted)"
cp "$B/README_P2.md" "$RES/$OUTREL/README.md"
cp "$B/A4R_P2_PRINTOUT.txt" "$RES/$OUTREL/A4R_P2_PRINTOUT.txt"
git -C "$RES" add -- "$OUTREL"
bad=$(git -C "$RES" diff --cached --name-only | grep -v "^$OUTREL/" || true)
[ -z "$bad" ] || die "something outside $OUTREL is staged: $bad"
git -C "$RES" commit -q -F "$B/MSG_P2.txt"
echo "   committed $(git -C "$RES" rev-parse --short=8 HEAD): $(git -C "$RES" log -1 --format=%s)"
say "DONE. The 13 re-run jobs are submitted and the record is committed. Nothing pushed: push with block A4R · P2b."
