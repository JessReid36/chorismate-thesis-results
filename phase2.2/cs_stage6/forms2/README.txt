forms2: the 10 run(s) kept as physical files, then read (cs6_forms2_harvest.sh).

Rule (Jessica, 18 October 2026): every output file of a finished job is downloaded and kept as a
physical file, not only reported.

1. PC archive (PC_ARCHIVES.tsv), in the archive folder on Jessica's PC: all 258 files of forms2 as they
   stood on hpc1 after the jobs had ended, together with hpc1's own HPC_MANIFEST.sha256, which is
   259 members in one hpc_all_files_forms2.tar.xz. hpc1 wrote HPC_MANIFEST.sha256 over its own files
   before the download; the archive was checked against hpc1's copy by sha256 after the download,
   and every archive member was checked against the manifest again where the archive lies.
2. In this repo: job.out, job.property.txt, job.engrad and every .xyz and .hess file of
   each run that wrote them; the two PBS logs
   run_<job>.pbs.out, and run_<job>.pbs.out.part<N> for each earlier submission if a job
   was submitted more than once; HPC_MANIFEST.sha256, INPUT_CHECKSUMS.sha256,
   INVENTORY.tsv (every file with its size and category) and OUTPUTS.sha256.
3. NOT in this repo: job.C1.tmp, job.bibtex, job.carthess, job.densities, job.densitiesinfo, job.fxc_cis1.tmp, job.fxc_cis2.tmp, job.fxc_cis3.tmp, job.fxc_cis4.tmp, job.fxc_cis5.tmp, job.fxc_cis6.tmp, job.fxc_cis7.tmp, job.gbw, job.grho_cis1.tmp, job.grho_cis2.tmp, job.grho_cis3.tmp, job.grho_cis4.tmp, job.grho_cis5.tmp, job.grho_cis6.tmp, job.grho_cis7.tmp, job.opt, job.pdb, job_IRC_B.E.tmp, job_IRC_B.EIJ.tmp, job_IRC_B.H.tmp, job_IRC_B.K.tmp, job_IRC_B.P0.tmp, job_IRC_B.PDAT.tmp, job_IRC_B.S.tmp, job_IRC_B.SHARK.KPRSCR.tmp, job_IRC_B.SM12.tmp, job_IRC_B.SP12.tmp, job_IRC_B.T.tmp, job_IRC_B.V.tmp, job_IRC_B.cpscfdata.tmp.0, job_IRC_B.densities, job_IRC_B.densitiesinfo, job_IRC_B.en.tmp, job_IRC_B.gbw, job_IRC_B.grad.tmp, job_IRC_B.grid.tmp, job_IRC_B.int.tmp, job_IRC_B.lastgrad, job_IRC_B.lastint, job_IRC_B.lastmm, job_IRC_B.lastscf, job_IRC_B.pdb, job_IRC_B.propint.tmp.0, job_IRC_B.shark_grid.tmp, job_IRC_F.E.tmp, job_IRC_F.EIJ.tmp, job_IRC_F.H.tmp, job_IRC_F.K.tmp, job_IRC_F.P0.tmp, job_IRC_F.PDAT.tmp, job_IRC_F.S.tmp, job_IRC_F.SHARK.KPRSCR.tmp, job_IRC_F.SM12.tmp, job_IRC_F.SP12.tmp, job_IRC_F.T.tmp, job_IRC_F.V.tmp, job_IRC_F.cpscfdata.tmp.0, job_IRC_F.densities, job_IRC_F.densitiesinfo, job_IRC_F.en.tmp, job_IRC_F.gbw, job_IRC_F.grad.tmp, job_IRC_F.grid.tmp, job_IRC_F.int.tmp, job_IRC_F.lastgrad, job_IRC_F.lastint, job_IRC_F.lastmm, job_IRC_F.lastscf, job_IRC_F.pdb, job_IRC_F.propint.tmp.0, job_IRC_F.shark_grid.tmp.
   Wavefunction and scratch files are excluded by this repository's own .gitignore, the split
   decided on 28 October 2026 for Diagnostic 14: this is a test of forms of input whose
   reading uses the text files kept here, and the inputs that would regenerate them are committed beside
   them. Every one of these files is in the PC archive with its sha256 in HPC_MANIFEST.sha256.
4. The harvest deletes nothing on hpc1.

job.out is present for 10 of the 10 run(s) and reports normal termination in 10. A run that did
not finish is a result and is kept as it is; the reader reports it.

The inputs were committed and pushed before any job was submitted; the harvest started from
results 2957bf3f. Every committed file hpc1 ran was checked against the committed one twice: by
sha256sum -c on hpc1 before the archive was made, and byte for byte between the archive's copies
and this repository's.

The archive is named hpc_all_files_forms2.tar.xz.
