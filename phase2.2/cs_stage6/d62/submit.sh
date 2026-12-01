#!/bin/bash
# submit.sh - submit the fourteen jobs of d62, round 1, each once. The chains' jobs wait on one another (afterok), as the
# SP package's submit.sh had them. Run on hpc1 by block P4. A job that has a record is never submitted again; run again
# after a stop, it submits only what has no record.
set -u
cd /home/18660916/system_development/phase2.2/cs_stage6/d62 || { echo "STOP: d62 is not on hpc1"; exit 1; }
REC=/home/18660916/system_development/phase2.2/cs_stage6/d62_SUBMITTED.txt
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
sub SP1 -
sub SP2 -
sub FR0 -
sub FTS -
sub FFI FTS
sub FRI FFI
sub FRF FRI
sub FPI FFI
sub HR0 -
sub HTS -
sub HFI HTS
sub HRI HFI
sub HRF HRI
sub HPI HFI
echo "submitted: $(grep -c . "$REC") of 14"
