d62m, NOTE 10 of DIAGNOSTIC 62: AMENDMENT 1's remedy (A1.4) at the reactant end of S_n03_k1's held chain, which
round 3, part 2b, read NOT A MINIMUM by A1.1. Two re-optimisations from d62k/H_n03_rirc's last geometry, its moving
atoms moved 0.10 A (largest atom) along the imaginary mode one way and the other (Hp_n03_rirc, Hm_n03_rirc), each
with the six single points of a design and a frequency job (_rircfreq); every file of d62m kept as a physical file,
then read (cs6_d62m_harvest.sh, cs6_d62m.py).

Rule (Jessica, 18 October 2026): every output file of a finished job is downloaded and kept as a
physical file, not only reported.

1. PC archive (PC_ARCHIVES.tsv names the archive folder): the 371 files of d62m as they stood on hpc1,
   together with hpc1's own manifest of them, HPC_MANIFEST.sha256. That is 372 members in one
   hpc_all_files_d62m.tar.xz, named from inside d62m. hpc1 wrote the manifest over its own files before
   the download; the archive was checked against hpc1's copy by sha256 after the download, and every
   archive member was checked against the manifest again where the archive lies.
2. In this repo, added by this harvest: for each step its job.out, job.property.txt, job.engrad, every
   .xyz, .hess and .opt file, and the in-job program's own record STAGE_RESULT.txt; for the single
   points that follow an optimisation also the job.inp, substrate.xyz and pc.pc the in-job program formed;
   the PBS logs job_<job>.pbs.out; HPC_MANIFEST.sha256, INVENTORY.tsv (every file with its size and category) and
   OUTPUTS.sha256.
3. NOT in this repo: job.C1.tmp, job.bibtex, job.densities, job.densitiesinfo, job.fxc_cis1.tmp, job.fxc_cis2.tmp, job.fxc_cis3.tmp, job.fxc_cis4.tmp, job.fxc_cis5.tmp, job.fxc_cis6.tmp, job.fxc_cis7.tmp, job.gbw, job.grho_cis1.tmp, job.grho_cis2.tmp, job.grho_cis3.tmp, job.grho_cis4.tmp, job.grho_cis5.tmp, job.grho_cis6.tmp, job.grho_cis7.tmp, job.pdb.
   Wavefunction and scratch files are excluded by this repository's own .gitignore, the split decided
   on 28 October 2026 for Diagnostic 14. Every one of these files is in the PC archive with its sha256
   in the manifest.
4. The harvest deletes nothing on hpc1.

job.out is present for 4 of the 4 steps and reports normal termination in 4; 12 single points that
follow an optimisation have an output. A step whose job stopped before it has no output: that is a
result and is kept as it is; the reader reports it.

The inputs were committed and pushed before any job was submitted; the harvest started from
results 55fbb24e. Every tracked file of d62m was checked against hpc1's twice: by sha256sum -c on hpc1
before the archive was made, and byte for byte between the archive's copies and this repository's.
