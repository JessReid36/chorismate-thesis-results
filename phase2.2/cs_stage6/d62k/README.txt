d62k, ROUND 3, PART 2b, of DIAGNOSTIC 62 (NOTE 9): the held chain of S_n03_k1, S_n06_k1 and S_n10_k1, each
begun from the held control's TS (d62t/Ht_ts) with the design's spheres: the TS search (H_<design>_ts), its
frequencies (_tsfreq), the IRC (_irc), the reactant end (_rirc) with its frequencies (_rircfreq) and the product end
(_pirc), and the single points on each optimised structure; every file of d62k kept as a physical file, then read
(cs6_d62k_harvest.sh, cs6_d62k.py).

Rule (Jessica, 18 October 2026): every output file of a finished job is downloaded and kept as a
physical file, not only reported.

1. PC archive (PC_ARCHIVES.tsv names the archive folder): the 1657 files of d62k as they stood on hpc1,
   together with hpc1's own manifest of them, HPC_MANIFEST.sha256. That is 1658 members in one
   hpc_all_files_d62k.tar.xz, named from inside d62k. hpc1 wrote the manifest over its own files before
   the download; the archive was checked against hpc1's copy by sha256 after the download, and every
   archive member was checked against the manifest again where the archive lies.
2. In this repo, added by this harvest: for each step its job.out, job.property.txt, job.engrad, every
   .xyz, .hess and .opt file, and the in-job program's own record STAGE_RESULT.txt; for the single
   points that follow an optimisation also the job.inp, substrate.xyz and pc.pc the in-job program formed;
   the PBS logs job_<job>.pbs.out; HPC_MANIFEST.sha256, INVENTORY.tsv (every file with its size and category) and
   OUTPUTS.sha256.
3. NOT in this repo: job.C1.tmp, job.bibtex, job.densities, job.densitiesinfo, job.fxc_cis1.tmp, job.fxc_cis2.tmp, job.fxc_cis3.tmp, job.fxc_cis4.tmp, job.fxc_cis5.tmp, job.fxc_cis6.tmp, job.fxc_cis7.tmp, job.gbw, job.grho_cis1.tmp, job.grho_cis2.tmp, job.grho_cis3.tmp, job.grho_cis4.tmp, job.grho_cis5.tmp, job.grho_cis6.tmp, job.grho_cis7.tmp, job.pdb, job_IRC_B.E.tmp, job_IRC_B.EIJ.tmp, job_IRC_B.H.tmp, job_IRC_B.K.tmp, job_IRC_B.K0.tmp, job_IRC_B.P0.tmp, job_IRC_B.PDAT.tmp, job_IRC_B.S.tmp, job_IRC_B.SC0.gridx1.tmp, job_IRC_B.SC0.gridx2.tmp, job_IRC_B.SC0.gridx3.tmp, job_IRC_B.SHARK.KPRSCR.tmp, job_IRC_B.SINV.gridx1_factor.tmp, job_IRC_B.SINV.gridx2_factor.tmp, job_IRC_B.SINV.gridx3_factor.tmp, job_IRC_B.SM12.tmp, job_IRC_B.SP12.tmp, job_IRC_B.SQRTVJ.tmp, job_IRC_B.T.tmp, job_IRC_B.V.tmp, job_IRC_B.VAUXJ.tmp, job_IRC_B.VCDJ.tmp, job_IRC_B.cpscfdata.tmp.0, job_IRC_B.densities, job_IRC_B.densitiesinfo, job_IRC_B.en.tmp, job_IRC_B.exc0.tmp, job_IRC_B.exc1.tmp, job_IRC_B.exc2.tmp, job_IRC_B.exc3.tmp, job_IRC_B.exc4.tmp, job_IRC_B.exc5.tmp, job_IRC_B.exc6.tmp, job_IRC_B.exc7.tmp, job_IRC_B.gbw, job_IRC_B.gpot0.tmp, job_IRC_B.gpot1.tmp, job_IRC_B.gpot2.tmp, job_IRC_B.gpot3.tmp, job_IRC_B.gpot4.tmp, job_IRC_B.gpot5.tmp, job_IRC_B.gpot6.tmp, job_IRC_B.gpot7.tmp, job_IRC_B.grad.tmp, job_IRC_B.grho0.tmp, job_IRC_B.grho1.tmp, job_IRC_B.grho2.tmp, job_IRC_B.grho3.tmp, job_IRC_B.grho4.tmp, job_IRC_B.grho5.tmp, job_IRC_B.grho6.tmp, job_IRC_B.grho7.tmp, job_IRC_B.grid.tmp, job_IRC_B.gridx1.tmp, job_IRC_B.gridx2.tmp, job_IRC_B.gridx3.tmp, job_IRC_B.int.tmp, job_IRC_B.lastgrad, job_IRC_B.lastint, job_IRC_B.lastmm, job_IRC_B.lastscf, job_IRC_B.opot0.tmp, job_IRC_B.opot1.tmp, job_IRC_B.opot2.tmp, job_IRC_B.opot3.tmp, job_IRC_B.opot4.tmp, job_IRC_B.opot5.tmp, job_IRC_B.opot6.tmp, job_IRC_B.opot7.tmp, job_IRC_B.orho0.tmp, job_IRC_B.orho1.tmp, job_IRC_B.orho2.tmp, job_IRC_B.orho3.tmp, job_IRC_B.orho4.tmp, job_IRC_B.orho5.tmp, job_IRC_B.orho6.tmp, job_IRC_B.orho7.tmp, job_IRC_B.pdb, job_IRC_B.propint.tmp.0, job_IRC_B.shark_grid.tmp, job_IRC_F.E.tmp, job_IRC_F.EIJ.tmp, job_IRC_F.H.tmp, job_IRC_F.K.tmp, job_IRC_F.K0.tmp, job_IRC_F.P0.tmp, job_IRC_F.PDAT.tmp, job_IRC_F.S.tmp, job_IRC_F.SC0.gridx1.tmp, job_IRC_F.SC0.gridx2.tmp, job_IRC_F.SC0.gridx3.tmp, job_IRC_F.SHARK.KPRSCR.tmp, job_IRC_F.SINV.gridx1_factor.tmp, job_IRC_F.SINV.gridx2_factor.tmp, job_IRC_F.SINV.gridx3_factor.tmp, job_IRC_F.SM12.tmp, job_IRC_F.SP12.tmp, job_IRC_F.SQRTVJ.tmp, job_IRC_F.T.tmp, job_IRC_F.V.tmp, job_IRC_F.VAUXJ.tmp, job_IRC_F.VCDJ.tmp, job_IRC_F.cpscfdata.tmp.0, job_IRC_F.densities, job_IRC_F.densitiesinfo, job_IRC_F.en.tmp, job_IRC_F.exc0.tmp, job_IRC_F.exc1.tmp, job_IRC_F.exc2.tmp, job_IRC_F.exc3.tmp, job_IRC_F.exc4.tmp, job_IRC_F.exc5.tmp, job_IRC_F.exc6.tmp, job_IRC_F.exc7.tmp, job_IRC_F.gbw, job_IRC_F.gpot0.tmp, job_IRC_F.gpot1.tmp, job_IRC_F.gpot2.tmp, job_IRC_F.gpot3.tmp, job_IRC_F.gpot4.tmp, job_IRC_F.gpot5.tmp, job_IRC_F.gpot6.tmp, job_IRC_F.gpot7.tmp, job_IRC_F.grad.tmp, job_IRC_F.grho0.tmp, job_IRC_F.grho1.tmp, job_IRC_F.grho2.tmp, job_IRC_F.grho3.tmp, job_IRC_F.grho4.tmp, job_IRC_F.grho5.tmp, job_IRC_F.grho6.tmp, job_IRC_F.grho7.tmp, job_IRC_F.grid.tmp, job_IRC_F.gridx1.tmp, job_IRC_F.gridx2.tmp, job_IRC_F.gridx3.tmp, job_IRC_F.int.tmp, job_IRC_F.lastgrad, job_IRC_F.lastint, job_IRC_F.lastmm, job_IRC_F.lastscf, job_IRC_F.opot0.tmp, job_IRC_F.opot1.tmp, job_IRC_F.opot2.tmp, job_IRC_F.opot3.tmp, job_IRC_F.opot4.tmp, job_IRC_F.opot5.tmp, job_IRC_F.opot6.tmp, job_IRC_F.opot7.tmp, job_IRC_F.orho0.tmp, job_IRC_F.orho1.tmp, job_IRC_F.orho2.tmp, job_IRC_F.orho3.tmp, job_IRC_F.orho4.tmp, job_IRC_F.orho5.tmp, job_IRC_F.orho6.tmp, job_IRC_F.orho7.tmp, job_IRC_F.pdb, job_IRC_F.propint.tmp.0, job_IRC_F.shark_grid.tmp.
   Wavefunction and scratch files are excluded by this repository's own .gitignore, the split decided
   on 28 October 2026 for Diagnostic 14. Every one of these files is in the PC archive with its sha256
   in the manifest.
4. The harvest deletes nothing on hpc1.

job.out is present for 14 of the 18 steps and reports normal termination in 14; 42 single points that
follow an optimisation have an output. A step whose job stopped before it has no output: that is a
result and is kept as it is; the reader reports it.

The inputs were committed and pushed before any job was submitted; the harvest started from
results d0908051. Every tracked file of d62k was checked against hpc1's twice: by sha256sum -c on hpc1
before the archive was made, and byte for byte between the archive's copies and this repository's.
