d62, round 1, FIRST PART: its files kept as physical files, then read (cs6_d62a_harvest.sh).

The first part is 1a (A_*), 1b (B_*) and the control's two reactants (F_R0, H_R0) with the single points
that follow each. It was collected while the chains were still running; the chains' files are not here
and are taken by another harvest.

Rule (Jessica, 18 October 2026): every output file of a finished job is downloaded and kept as a
physical file, not only reported.

1. PC archive (PC_ARCHIVES_a.tsv names the archive folder): the 973 files of the first part as they
   stood on hpc1 after its four jobs had ended, together with hpc1's own manifest of them,
   HPC_MANIFEST_a.sha256. That is 974 members in one hpc_all_files_d62a.tar.xz,
   named from inside d62. hpc1 wrote the manifest over its own files before the download; the archive
   was checked against hpc1's copy by sha256 after the download, and every archive member was checked
   against the manifest again where the archive lies.
2. In this repo: job.out, job.property.txt, job.engrad and every .xyz, .hess and .opt file of each run
   and step that wrote them; for the single points that follow an optimisation also the job.inp and
   substrate.xyz the in-job program formed, and each step's STAGE_RESULT.txt; the four PBS logs
   job_<job>.pbs.out; HPC_MANIFEST_a.sha256, INVENTORY_a.tsv (every file with its size and
   category) and OUTPUTS_a.sha256.
3. NOT in this repo: job.C1.tmp, job.bibtex, job.densities, job.densitiesinfo, job.fxc_cis1.tmp, job.fxc_cis2.tmp, job.fxc_cis3.tmp, job.fxc_cis4.tmp, job.fxc_cis5.tmp, job.fxc_cis6.tmp, job.fxc_cis7.tmp, job.gbw, job.grho_cis1.tmp, job.grho_cis2.tmp, job.grho_cis3.tmp, job.grho_cis4.tmp, job.grho_cis5.tmp, job.grho_cis6.tmp, job.grho_cis7.tmp, job.pdb.
   Wavefunction and scratch files are excluded by this repository's own .gitignore, the split decided
   on 28 October 2026 for Diagnostic 14. Every one of these files is in the PC archive with its sha256
   in the manifest.
4. The harvest deletes nothing on hpc1.

job.out is present for 32 of the 32 runs and steps of the first part and reports normal termination in
32; 8 single points that follow an optimisation have an output. What did not finish is a result and
is kept as it is; the reader reports it.

The inputs were committed and pushed before any job was submitted; the harvest started from results
f5efcb6f. Every committed file of the first part was checked against hpc1's twice: by sha256sum -c on
hpc1 before the archive was made, and byte for byte between the archive's copies and this repository's.
