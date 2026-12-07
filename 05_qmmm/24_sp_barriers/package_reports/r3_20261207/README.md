# SP package reader, run 3, with the thermal step and the collection of the three re-run folders (7 December 2026)

The third run of the committed package reader under SP_AMENDMENT2.txt A2.9, made after the 13 re-run jobs of
SP_AMENDMENT4.txt A4.2 had ended (A4.7). A2.9 says the reader "is run once every package job has ended and again after
every re-run; each output is committed whatever it shows, and the result is the first output with nothing undecided".
This folder is that output, committed as it came out of hpc1, with no interpretation added. The reader's own text says
whether it is PROVISIONAL or FINAL.

It is also the first run of `sp_thermo.py` (SP_C1_THERMAL.txt C1.6: "sp_thermo.py runs on the same folders as
spa_package.py, at every package reader run from now on").

## What was done, in order (scripts_as_run/)

1. **Checks on hpc1**, before anything was written outside a staging folder:
   - the reader, its statistics module, `spa_report.py`, `spa_stage.py`, `c4_bands.tsv` and frame 820's two outputs
     against the sha256 the record gives (SP_AMENDMENT4.txt, SP_AMENDMENT2.txt, SP_C1_THERMAL.txt C1.6);
   - 30 md and 3 ci run folders present;
   - `qstat` answered and listed none of the package's job ids (`QSTAT.txt`);
   - each of the 13 re-run jobs had ended with its last line (`RERUN_JOBS.txt`), so no job had vanished and no
     `LEFT_QUEUE.txt` was written (A4.3, A4.7);
   - a UTF-8 encoding for the files Python opens (see "Encoding" below).
2. **`sp_thermo.py` and `test_sp_thermo.py`** (code repo, tier1-realism, as SP_C1_THERMAL.txt C1.8 names them) were
   placed beside `spa_package.py` on hpc1. Nothing was overwritten.
3. **Tests under hpc1's Python** (C1.8: "Before the first reader run, they are run on hpc1"): `SELFTEST.txt`,
   `SELFTEST_C1.txt`, `TEST_SP_THERMO.txt`. A failure here would have stopped the block before the reader ran.
4. **The collection of the three re-run folders** (A2.10, A4.7): a sha256 manifest of every file of f20000_r8_a1,
   f36665_r8_a1 and f50892_r8_a1 (`A4_RERUN_FOLDERS.MANIFEST.sha256`, with `A4_RERUN_FOLDERS.LINKS.tsv` for the
   symbolic links) and one archive of the three folders (`PC_ARCHIVE.tsv`). The folders were hashed again after the
   archive was made and had not changed.
5. **Frame 36665's two ts_freq records side by side** (A4.7): `TS_FREQ_36665_TWO_RECORDS.txt`. Reported only.
6. **Reader run 3**: `spa_report.py` on every run folder, `spa_package.py`, then `sp_thermo.py` with `--f820`.
   From this step on the block did not stop, whatever the programs printed. The exact commands and their exit codes are
   in `RUN_INFO.txt`.
7. **On the PC**: this folder was fetched and checked against `SHA256SUMS`; the archive was downloaded to the external
   drive, its sha256 compared with hpc1's, and every file in it hashed and compared with the manifest
   (`DRIVE_COPY.txt`). Then this commit was made. The verdict lines were printed on the PC only after the commit.

## Files

| file | what it is |
|---|---|
| `SP_PACKAGE_REPORT.txt` | `spa_package.py`'s report: per-frame states and values, attrition and the selectivity check (A2.2), the ensemble statistics (A2.3), the cycle counts (A2.6), the surroundings check (A2.4), the Phase 1 barrier or why not, and the records-against-outputs verdict |
| `SP_PACKAGE_TABLE.tsv` | `spa_package.py`'s per-frame table (the TSV A2.9 names) |
| `SP_C1_REPORT.txt`, `SP_C1_TABLE.tsv` | `sp_thermo.py`'s report and per-frame table (SP_C1_THERMAL.txt C1.6) |
| `SPA_REPORT_ALL.txt` | `spa_report.py`'s full report of every run folder (A2.2) |
| `SELFTEST.txt`, `SELFTEST_C1.txt`, `TEST_SP_THERMO.txt` | the selftests of the two programs and `test_sp_thermo.py`, under hpc1's Python |
| `TS_FREQ_36665_TWO_RECORDS.txt` | frame 36665's first-run and re-run ts_freq records, as they are, with the lines that differ |
| `RERUN_JOBS.txt` | the 13 re-run jobs: PBS id, state of the job output, walltime, each step's record status |
| `QSTAT.txt` | `qstat -u` at the time of the run |
| `FOLDERS.txt` | the run folders the reader was given |
| `A4_RERUN_FOLDERS.MANIFEST.sha256`, `A4_RERUN_FOLDERS.LINKS.tsv`, `PC_ARCHIVE.tsv` | the collection: every file of the three re-run folders with its sha256, their symbolic links, and the archive's name, size and sha256 |
| `DRIVE_COPY.txt` | where the archive is on the external drive, and the result of checking it there |
| `RUN_INFO.txt` | date, host, Python version, encoding, queue state, the exact commands with their exit codes, the sources' sha256 |
| `SHA256SUMS` | the sha256 of the files hpc1 wrote into this folder, checked on the PC before this commit |
| `REMOTE_LOG.txt` | everything the hpc1 part printed |
| `R3_PRINTOUT.txt` | the PC's terminal output up to this commit (second bundle) |
| `R3_PRINTOUT_first_bundle.txt` | the first bundle's terminal output, which stopped at a connection timeout before anything was started on hpc1 |
| `*.stderr.txt` | present only if one of the three programs of step 6 wrote to stderr |
| `scripts_as_run/` | `R3.sh` (PC), `sp_r3_remote.sh` (hpc1) and `verify_tar.py` (the check of the archive on the drive) |

## The PC block's two bundles

The first bundle (cs_sp_r3_20261207) was started on 7 December 2026 at 09:29. Its PC part opened a new login to hpc1 for
every step, and the seventh login within a few seconds timed out ("Connection timed out"), after the three files had been
copied to hpc1's staging folder and before anything was started there (`R3_PRINTOUT_first_bundle.txt`, if present). The
second bundle (cs_sp_r3b_20261207) is the one that ran. It differs only in `R3.sh`: one connection to hpc1 kept for the
whole block, a failed login or copy tried again, and hpc1's progress asked for every 30 s. What runs on hpc1
(`sp_r3_remote.sh`, `sp_thermo.py`, `test_sp_thermo.py`) is the same in both.

## Encoding

Every ORCA 6.0.1 output holds two author names with non-ASCII letters, in UTF-8 (in the list of contributors and in the
citations). `sp_thermo.py` opens its files with the session's encoding, and Python 3.6 reads ASCII only when the session
has no UTF-8 locale; it would then have refused every `freq.out`. The block therefore checks the encoding before the
reader runs and, where needed, sets a UTF-8 locale (`LC_ALL`), which `RUN_INFO.txt` records. This changes no program and
no number: it only lets the files be opened. `spa_report.py` and `spa_package.py` read with replacement of undecodable
bytes and are unaffected.

## Known before this run

Two read-only looks at hpc1 on 7 December 2026 (Project notes of that day). They printed status words, file names,
sizes and checksums, and no energy, barrier or thermal value:
- all 13 re-run jobs had ended with their last line, and every re-run step's `STAGE_RESULT.txt` said PASS;
- the four files `sp_thermo.py` opens were present as plain files in all 118 frequency folders that have a record;
- the programs and frame 820's outputs on hpc1 matched their recorded sha256.
The package's energies and barriers had been seen in reader runs 1 and 2 (SP_AMENDMENT4.txt, WHAT HAS BEEN SEEN). No
zero-point, thermal or enthalpy value of the package had been read (SP_C1_THERMAL.txt C1.0). In the rehearsal of this
block on a stand-in built from frame 42436's committed archives, `sp_thermo.py`'s output was reduced to counts and its
verdict line; its values were not printed.

## Not in this commit

The run folders' own outputs are not in this repository, except frame 42436's. The archive of the three re-run folders is
on the external drive (and still on hpc1); the other folders are in the full copy of hpc1 of 27-28 November
(00_admin/hpc_full_copy_20261127, batch 06). Committing the readable outputs of every run folder (A2.10) remains to be
done as a separate step. Nothing was deleted on hpc1, the PC or the drive.
