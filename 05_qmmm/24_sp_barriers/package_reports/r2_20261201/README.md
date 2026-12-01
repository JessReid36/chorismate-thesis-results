# SP package reader, run 2, and SP_AMENDMENT4 A4.6 steps 1–4 (1 December 2026)

This is the output of part 1 of the A4.6 bundle on hpc1, committed as it came out (SP_AMENDMENT2.txt A2.9: "each output is committed whatever it shows"). It covers steps 1–4 of SP_AMENDMENT4.txt A4.6, as SP_AMENDMENT4_ERRATUM1.txt corrects step 4. Nothing was renamed or submitted.

It came from two runs:
- **`a4r.py p1`, 19:36** (printout `A4R_P1_PRINTOUT_run1.txt`).
  - It ran steps 1–3 and wrote this folder's reader and test files.
  - It then stopped in step 4 at f36665_r8_a1's GENERATOR_LOG.txt. That log's run-list line names the 32 folders x94 generated together; today's generation made 3.
  - The script had wrongly required that log to be identical. See the erratum's last section.
- **`a4r.py p1b`** (record `A4_P1_RECORD.txt`, printout `A4R_P1B_PRINTOUT.txt`).
  - It checked what steps 1–3 had left, re-comparing reader run 2 from the files.
  - It repeated step 1's queue, folder and disk checks.
  - It compared the generation for all three folders, every file, allowing only the run-list line to differ.

| file | what it is |
|---|---|
| `SP_PACKAGE_REPORT.txt`, `SP_PACKAGE_TABLE.tsv` | **reader run 2**: the amended `spa_package.py` (498a2142) on every run folder, after LEFT_QUEUE.txt was written |
| `OLD_READER_REPORT.txt`, `OLD_READER_TABLE.tsv` | the committed `spa_package.py` (64d1efb6) on the same folders at the same moment. It equals reader run 1 exactly, and reader run 2 differs from it only where A4.5 allows |
| `SPA_REPORT_ALL.txt` | `spa_report.py`'s report of every run folder |
| `TEST_A4.txt`, `SELFTEST.txt` | the 19-case old-against-new test and the statistics selftest, both under hpc1's Python 3.6.8 |
| `LEFT_QUEUE_<folder>.txt` | copies of the three LEFT_QUEUE.txt files written in the run folders (A4.3) |
| `GENERATION.txt`, `GEN_LISTING.txt` | the generator's output, and the sha256 of every generated file and link. Part 2 checks the generation against this listing before it copies anything |
| `QSTAT_P1.txt` | every PBS id in the three folders' SUBMITTED files, each unknown to PBS |
| `A4_P1_RECORD.txt` | p1b's record. It ends with `A4R_P1_DONE` |
| `SHA256SUMS` | the sha256 of the files above, taken on hpc1 and checked on the PC |
| `A4R_P1_PRINTOUT_run1.txt`, `A4R_P1B_PRINTOUT.txt` | the two runs' terminal output, as the PC saw it |
| `scripts_as_run/` | `a4r_v1.py` (the 19:36 run), `a4r.py` (p1b, and part 2), and the PC scripts |

What changed on hpc1 in part 1, and nothing else:
- `LEFT_QUEUE.txt` in f20000_r8_a1, f36665_r8_a1 and f50892_r8_a1;
- `spa_package.py` replaced by 498a2142, with the committed 64d1efb6 kept in `superseded_a4/` beside copies of `spa_report.py` and `spa_package_stats.py`;
- the staging folder `staging/a4r_20261201/`, which holds the scripts (the first kept as `a4r_v1.py`) and the scratch generation in `gen/`;
- this folder.

The nodes the stopped jobs ran on (from their ORCA `*.hostnames` files, in the first run's printout):
- f20000's job_ts ran on comp036. That is the node on which six job_r0 jobs failed at dispatch on 22 October (SP_PACKAGE_STATUS_20261028.md §3).
- f36665's job_ts_freq_irc and f50892's job_r_irc both ran on comp043, and stopped 2 s apart.
