#!/bin/bash
# submit.sh - submit the 4 jobs of STAGE6_DIAGNOSTIC62_AMENDMENT1_20261207.txt, A1.3 (d62t): HTT HPT HRT FRT, each once.
# Run on hpc1 by block Q4. None waits on another. A job that has a record is never submitted again; run again after a
# stop, it submits only what has no record.
set -u
cd /home/18660916/system_development/phase2.2/cs_stage6/d62t || { echo "STOP: d62t is not on hpc1"; exit 1; }
REC=/home/18660916/system_development/phase2.2/cs_stage6/d62t_SUBMITTED.txt
sha256sum -c --quiet INPUT_CHECKSUMS.sha256 || { echo "STOP: an input of d62t on hpc1 is not the committed one."; exit 1; }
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
sub HTT
sub HPT
sub HRT
sub FRT
echo "submitted: $(grep -c . "$REC") of 4"
