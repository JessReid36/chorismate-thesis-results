#!/bin/bash
# submit.sh first | rest - submit the bands of round 3, 2c, of DIAGNOSTIC 62 (d62q; STAGE6_DIAGNOSTIC62_NOTE14_20261223.txt), each once.
# first: the band of S_n06_k1 alone (the text: "THE FIRST BAND GOES ALONE and is checked before any other").
# rest:  the other two, only when the first-job check of this set is recorded as PASSED beside the folder on hpc1.
# A job that has a record is never submitted again.
set -u
cd /home/18660916/system_development/phase2.2/cs_stage6/d62q || { echo "STOP: d62q is not on hpc1"; exit 1; }
REC=/home/18660916/system_development/phase2.2/cs_stage6/d62q_SUBMITTED.txt
MARK=/home/18660916/system_development/phase2.2/cs_stage6/d62q_FIRSTJOB_CHECK.txt
sha256sum -c --quiet INPUT_CHECKSUMS.sha256 || { echo "STOP: an input of d62q on hpc1 is not the committed one."; exit 1; }
idof() { if [ -s "$REC" ]; then grep "^$1 " "$REC" | cut -d' ' -f2 | tail -n 1; fi; }
sub() {   # job
  local id
  id="$(idof "$1")"
  if [ -n "$id" ]; then echo "$1 was submitted before as $id: not submitted again"; return 0; fi
  if [ -e "job_$1.pbs.out" ] || [ -e ".running_$1" ]; then echo "STOP: $1 has a log or a lock but no record of its submission. Tell Claude."; exit 1; fi
  id="$(qsub "job_$1.pbs" 2>&1 | tail -n 1)"
  case "$id" in [0-9]*) ;; *) echo "STOP: qsub did not return a job number for $1: $id. A job submitted before it stays submitted; run this again later and it submits only the rest."; exit 1 ;; esac
  echo "$1 $id" >> "$REC" || { echo "STOP: $1 was submitted as $id but its record could not be written. Do not run this again; tell Claude."; exit 1; }
  echo "$1 submitted: $id"
}
case "${1:-}" in
  first)
    sub QB06
    echo "submitted: $(grep -c . "$REC") of 3 (the first band goes alone)" ;;
  rest)
    [ -n "$(idof QB06)" ] || { echo "STOP: the first band (QB06) has no record of its submission."; exit 1; }
    [ -s "$MARK" ] && head -n 1 "$MARK" | grep -q '^PASSED [0-9a-f]\{64\}$' || { echo "STOP: the first-job check is not recorded as PASSED on hpc1. The other bands wait for it."; exit 1; }
    sub QB03
    sub QB10
    echo "submitted: $(grep -c . "$REC") of 3" ;;
  *) echo "STOP: say first or rest."; exit 1 ;;
esac
