# SP_AMENDMENT4 A4.6 steps 5–6: the re-runs set up and submitted (1 December 2026)

This is the output of `a4r.py p2` on hpc1. Before writing anything, it repeated every check of part 1 (package_reports/r2_20261201/). It then set up and submitted the re-runs of SP_AMENDMENT4.txt A4.2.

| run folder | renamed | jobs submitted (afterok as submit.sh) | kept with their records |
|---|---|---|---|
| f20000_r8_a1 | ts → ts_stop1 | job_ts, job_ts_freq_irc, job_r_irc, job_r_irc_freq, job_p_irc, job_p_irc_freq | job_r0, job_r0_freq |
| f36665_r8_a1 | ts_freq → ts_freq_stop1, irc → irc_stop1 | job_ts_freq_irc, job_r_irc, job_r_irc_freq, job_p_irc, job_p_irc_freq | job_ts, job_r0, job_r0_freq |
| f50892_r8_a1 | r_irc → r_irc_stop1 | job_r_irc, job_r_irc_freq | job_ts, job_ts_freq_irc, job_p_irc, job_p_irc_freq, job_r0, job_r0_freq |

In each folder:
- Each LEFT_QUEUE.txt line moved into the stopped step's `_stop1` folder.
- Fresh step folders were copied from part 1's generation and checked file by file.
- `a4_rerun/` holds the job scripts submitted (A3's memory requests: job_ts 250 GB, the others 64 GB), the generation's `GENERATOR_LOG.txt`, `RERUN_A4.txt` and `SUBMITTED_A4` (the new ids).
- `SUBMITTED` was kept as `SUBMITTED_stop1`, and a new eight-line `SUBMITTED` gives the re-run jobs their new ids.
- The folder's own job scripts and `GENERATOR_LOG.txt` were left as they were.

No ORCA output was changed or deleted.

| file | what it is |
|---|---|
| `A4_P2_RECORD.txt` | everything the run printed. It ends with `A4R_P2_DONE` |
| `<folder>_SUBMITTED`, `<folder>_SUBMITTED_stop1`, `<folder>_a4_rerun_SUBMITTED_A4`, `<folder>_a4_rerun_RERUN_A4.txt` | copies from each run folder |
| `QSTAT_AFTER.txt` | `qstat -u` right after submission |
| `SHA256SUMS` | the sha256 of the files above, taken on hpc1 and checked on the PC |
| `A4R_P2_PRINTOUT.txt` | the terminal output, as the PC saw it |

Next (A4.7): once the 13 jobs have ended, the collection (A2.10), then reader run 3.
