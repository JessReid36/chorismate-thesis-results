#!/bin/bash
# submit.sh - submit the 15 jobs of round 3, part 2b, of DIAGNOSTIC 62 (d62k; STAGE6_DIAGNOSTIC62_NOTE9_20261209.txt), each once: KT03 KF03 KR03 KQ03 KP03 KT06 KF06 KR06 KQ06 KP06 KT10 KF10 KR10 KQ10 KP10.
# Run on hpc1 by block K4. In a design's chain KF waits on KT, KR and KP on KF, and KQ on KR (afterok), as round 1's submit.sh had its chains. A job that has a record is never submitted again; run again after a stop, it
# submits only what has no record.
set -u
cd /home/18660916/system_development/phase2.2/cs_stage6/d62k || { echo "STOP: d62k is not on hpc1"; exit 1; }
REC=/home/18660916/system_development/phase2.2/cs_stage6/d62k_SUBMITTED.txt
sha256sum -c --quiet INPUT_CHECKSUMS.sha256 || { echo "STOP: an input of d62k on hpc1 is not the committed one."; exit 1; }
idof() { if [ -s "$REC" ]; then grep "^$1 " "$REC" | cut -d' ' -f2 | tail -n 1; fi; }
sub() {   # job, the job it waits on or -
  local id did
  id="$(idof "$1")"
  if [ -n "$id" ]; then echo "$1 was submitted before as $id: not submitted again"; return 0; fi
  if [ -e "job_$1.pbs.out" ] || [ -e ".running_$1" ]; then echo "STOP: $1 has a log or a lock but no record of its submission. Tell Claude."; exit 1; fi
  if [ "$2" = "-" ]; then id="$(qsub "job_$1.pbs" 2>&1 | tail -n 1)"
  else
    did="$(idof "$2")"
    if [ -z "$did" ]; then echo "STOP: $1 waits on $2, which has no record. Tell Claude."; exit 1; fi
    id="$(qsub -W depend=afterok:"$did" "job_$1.pbs" 2>&1 | tail -n 1)"
  fi
  case "$id" in [0-9]*) ;; *) echo "STOP: qsub did not return a job number for $1: $id. Jobs submitted before it stay submitted; run this again later and it submits only the rest."; exit 1 ;; esac
  echo "$1 $id" >> "$REC" || { echo "STOP: $1 was submitted as $id but its record could not be written. Do not run this again; tell Claude."; exit 1; }
  echo "$1 submitted: $id"
}
sub KT03 -
sub KF03 KT03
sub KR03 KF03
sub KQ03 KR03
sub KP03 KF03
sub KT06 -
sub KF06 KT06
sub KR06 KF06
sub KQ06 KR06
sub KP06 KF06
sub KT10 -
sub KF10 KT10
sub KR10 KF10
sub KQ10 KR10
sub KP10 KF10
echo "submitted: $(grep -c . "$REC") of 15"
