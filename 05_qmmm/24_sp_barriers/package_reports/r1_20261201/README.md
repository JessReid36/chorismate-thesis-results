# SP package reader, run 1 (1 December 2026)

The first run of the committed package reader under SP_AMENDMENT2.txt A2.9. The amendment says the reader "is run once
every package job has ended and again after every re-run; each output is committed whatever it shows, and the result
is the first output with nothing undecided". This folder is that first output, committed as it came out of hpc1, with
no interpretation added.

| file | what it is |
|---|---|
| `SP_PACKAGE_REPORT.txt` | `spa_package.py`'s report: per-frame states and values, attrition and the selectivity check (A2.2), the ensemble statistics (A2.3), the cycle counts (A2.6), the surroundings check (A2.4), the Phase 1 barrier or why not, and the records-against-outputs verdict. It is marked PROVISIONAL or FINAL in its own text. |
| `SP_PACKAGE_TABLE.tsv` | `spa_package.py`'s per-frame table (the TSV A2.9 names) |
| `SPA_REPORT_ALL.txt` | `spa_report.py`'s full report of every run folder, committed beside the package's output (A2.2) |
| `SELFTEST.txt` | `spa_package.py selftest`: the statistics against the embedded reference values |
| `RUN_INFO.txt` | date, host, Python version, queue state, the exact commands and the sources' sha256 |
| `SHA256SUMS` | the sha256 of the five files above, taken on hpc1 and checked on the PC before this commit |
| `R1_PRINTOUT.txt` | the terminal output of the run, as the PC saw it |

The sources were checked on hpc1, before the run, against the sha256 that SP_AMENDMENT2.txt records: spa_package.py
64d1efb6, spa_package_stats.py dcd2bced, spa_report.py c1e37662 and spa_stage.py eedf52fd; c4_bands.tsv f5c5d2da.

Known before this run (Project notes of 1 December, disclosed in SP_A2_8_RECORDS_20261201.txt):
- The surroundings check's six run folders had been read by hand on hpc1 that day.
- Frame 20000's S = md job_ts left no job output file (job_ts.pbs.out). The reader classifies a job with no job output
  file as "not started", whatever its step folder holds.

The run folders' outputs are not in this repo yet; their collection (A2.10) is a separate step. The full copy of hpc1
taken on 27–28 November (00_admin/hpc_full_copy_20261127, batch 06) holds them on the external drive.
