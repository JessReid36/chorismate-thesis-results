# PHASE1_AUDIT_CHECKLIST.md

Audit of the Phase-1 QM/MM barrier against the two reference papers, with a
decision and a fix for each flag. The aim is not to copy the published protocol
but to be able to say, for every difference, either "this matches the
literature" or "this differs, deliberately, and here is why it is better".

**Reference papers**

- **Claeyssens et al. 2011** (Org. Biomol. Chem. 9, 1578) — QM/MM reaction-path
  science reference. 16 enzyme pathways, 24 in water. B3LYP/6-31G(d)/CHARMM27,
  QM region = chorismate only (24 atoms), electrostatic embedding, no link
  atoms. Average enzyme barrier **11.3**, water **17.4** kcal/mol.
- **Agbaglo & DeYonker 2024** (nihms1987271) — MD protocol source. 20 ns MD,
  **250 snapshots**, QM-cluster models, ΔG‡ = **10.34 ± 2.62** kcal/mol.

**This work, frame 820:** +16.00 kcal/mol. B3LYP-D3BJ/def2-SVP/CPCM(4),
QM = 24 atoms, 102-atom movable region, ff14SB/GAFF/TIP3P.

---

## Should the running jobs be stopped?

**No.** The five reactant→scan→product→NEB chains in progress are valid work
under a defensible protocol, and their output is needed no matter which
decisions below are taken:

- They give the spread of the barrier under the current protocol, which is the
  quantity missing from the thesis today.
- Items 1, 2, 5 and 6 below are read-only analyses that run alongside them on
  the login node and cost nothing.
- Item 4 (the sampling-protocol decision) is better made *with* the spread in
  hand than without it. If the spread turns out to be small and centred near
  16.00, the protocol difference is the explanation for the gap with Claeyssens
  and becomes a finding. If the spread is large and straddles 11–16, snapshot
  variance is the explanation and no protocol change is needed.

Let them finish. Nothing below is invalidated by their completion.

---

## A. Flags to fix before the barrier is quoted

### A1. The 3.7 Å near-attack cutoff is unsourced  ☐

`step11c` calls 3.7 Å "the NAC threshold" and `step12a` uses it as a hard
filter, but no source is cited. Hur & Bruice's NAC definition includes angular
criteria as well as a distance. If 3.7 Å is not theirs, the selection filter is
undocumented and an examiner can ask where it came from.

**Fix.** Read the Hur & Bruice definition and either cite it or state the
criterion as this work's own with a geometric justification. If their definition
includes angles, record whether the selected frames satisfy those too — the
trajectory is still on disk, so this is a read-only re-analysis.

**Effort:** an afternoon of reading plus a short script.

### A2. The selection log was never committed  ☐

`step12a_select.sh` prints the per-site competence percentages and the
qualification decision, but that output is not in either repo. There is
currently no committed record of *why* CHA#1 and CHA#3 were excluded.

**Fix.** Re-run `step12a_select.sh` with the same arguments (stride 5, N 12,
3.2, 3.7, 0.5) and commit the log. The script is deterministic and read-only on
the trajectory, so this reproduces the existing manifest exactly and simply
captures the reasoning. **Verify the regenerated manifest is byte-identical to
the committed one** — if it is not, something has changed and that is itself a
finding.

**Effort:** minutes.

### A3. All 12 frames come from one site, contradicting the stated intent  ☐

`step11_trajectory_analysis.md` states the criterion as *"Draws from all three
sites, weighted toward CHA#2"*. The manifest is 12/12 CHA#2. The `site_min=0.5`
filter excluded CHA#1 and CHA#3, whose mean forming distances (4.15 and 3.83 Å)
lie above the 3.7 Å cutoff.

This is not necessarily wrong — competent frames are the ones you want, and
CHA#2 is described as "a textbook Michaelis complex" with Arg90–O13 locked at
2.92 Å for 100% of frames. But the ensemble samples conformational variation
**within a single active site**, not across three, and the note says otherwise.

**Fix.** Decide and document. Two defensible positions:

- *Keep one site.* Argue that a barrier ensemble should sample competent
  conformations, and that CHA#1/#3 are transiently bound rather than
  catalytically poised. Correct the `step11` note so intent matches outcome.
- *Add the other sites.* Argue that site asymmetry at 20 ns is finite-sampling
  symmetry-breaking (as `step11` itself concludes) and that excluding two of
  three sites discards real conformational diversity. This would need frames
  drawn from CHA#1/#3 during their competent excursions.

**Recommendation:** keep one site and correct the note. The excluded sites fail
the near-attack criterion on average, so paths from them would start further
from reaction and are not comparable. But say so explicitly.

### A4. Frame 820 is not a representative frame  ☐

Frame 820 is **idx 1 — the earliest competent frame in time**, chosen by
position in the list rather than by any property. Among the twelve:

- Arg90–O13 = 3.130 Å, **9th of 12** (median 2.889, so 0.24 Å looser than typical)
- forming distance 3.220 Å, **4th of 12** (tighter than typical)

Since the literature attributes TS stabilisation largely to Arg90, a loose
Arg90 contact is the condition under which a high barrier would be expected —
and the barrier is high. This is an observation, not a demonstrated cause.

**Fix, in order of increasing cost:**

1. *Report the ensemble mean as the Phase-1 barrier*, with frame 820 identified
   as the fully characterised member. Cheapest and matches the literature, which
   quotes averages.
2. *Additionally* run the full characterisation — reduced-region TS
   optimisation, frequencies, IRC — on a **median frame** (14155: Arg90 2.920,
   form 3.284, both near the middle). This would let the thesis say the saddle
   is genuine on a representative frame, not only on an atypical one.
3. Full characterisation on every frame. Not warranted.
   *[Superseded: SP_PLAN.txt (12 October 2026) adopted full characterisation on every ensemble frame - TS search,
   frequencies, IRC and the minima reached from the IRC ends - by the stationary-point protocol of SP_AMENDMENT1.txt
   and SP_AMENDMENT2.txt. Correction recorded 1 Dec 2026 under SP_AMENDMENT2.txt A2.8 (results repo, 05_qmmm/24_sp_barriers/).]*

**Recommendation:** do 1, and do 2 if the ensemble shows frame 820 to be an
outlier. Option 2 is roughly one extra frame's worth of TS work.

### A5. Sample size may be too small  ☐

My earlier advice that five frames would suffice assumed a spread of ~0.7
kcal/mol. That was a guess where a measured value was available: **Agbaglo
report ±2.62 kcal/mol across 250 snapshots of this enzyme.** If the spread here
is comparable, n = 5 gives a standard error near ±1.2 and n = 12 near ±0.76.
Against a 3.3 kcal/mol discrepancy with experiment, ±1.2 cannot resolve
anything.

Claeyssens used **16** enzyme pathways.

**Fix.** Run all twelve. The remaining six are already prepared on disk by
`step19a`. Decide after the first five report: if the sample standard deviation
is under ~1 kcal/mol, twelve is comfortably enough; if it approaches Agbaglo's
2.62, twelve is the minimum and the sem should be quoted prominently.

**Effort:** six more frames × (reactant + scan + product + NEB), in parallel.

### A6. No autocorrelation analysis justifies frame independence  ☐

The twelve frames are spaced ~1,670 ps apart, which is almost certainly enough
for independence, but nothing demonstrates it. A mean over correlated samples
has a smaller *apparent* error than it deserves, so this bears directly on the
error bar being quoted.

**Fix.** Compute the autocorrelation time of the forming C1–C6 distance and of
the Arg90–O13 contact over the production trajectory, and confirm the frame
spacing exceeds it — ideally by several multiples. Read-only on `prod.nc`, using
the existing stdlib NetCDF reader from `step11c` (cpptraj is broken
cluster-wide).

**Bonus:** this also gives an effective sample size, which is the honest
denominator for the standard error.

**Effort:** one script, minutes to run.

### A7. The transition state has two imaginary modes, not one  ☑ (resolved 12 Oct 2026: one; see the resolution below)

`05_qmmm/18c_reduced_region/ts_frequencies_summary.txt` lists **−313.30 cm⁻¹**
and **−18.65 cm⁻¹**, both flagged `***imaginary mode***`. The header of that same
file, and `phase1_system_dev/BARRIER_FINAL.md`, both state "one imaginary mode".
`WRITEUP_INDEX.md` already records the discrepancy and asks whether the
reduced-region TS is a clean first-order saddle.

A strict first-order saddle has exactly one imaginary frequency. A second small
imaginary mode in a partially frozen QM/MM region is commonly a numerical
artefact of the frozen boundary rather than a real instability, and modes below
roughly 50 cm⁻¹ are often treated as such — but that convention has not been
established for this system, and citing it without support would repeat the kind
of unsourced inference this audit exists to catch.

**Fix, in order of increasing cost:**

1. Report both modes and state the interpretation as provisional. Cheapest, and
   honest.
2. Displace the TS along the −18.65 cm⁻¹ mode and re-optimise. If it returns to
   the same saddle, the mode is an artefact of the frozen region; if it descends,
   it is real and the structure is a second-order saddle.
3. Recompute the Hessian with a larger movable region. Expensive, and only
   warranted if (2) is ambiguous.

**This also affects the ensemble.** `step19b_collect.py` reports NEB-CI barriers
on the grounds that the frame-820 saddle is fully characterised. If that saddle
is not a clean first-order saddle, the licence for the proxy is weaker than
stated. Resolving this is therefore a prerequisite for the ensemble write-up, not
an aside.

**Note on provenance:** two notes committed during this audit — the earlier
versions of this checklist and of `PHASE1_ENSEMBLE_NOTES.md` — asserted a single
imaginary mode, following `BARRIER_FINAL.md` rather than the frequency table.
Both have been corrected.

**Resolution (12 October 2026).** The two values are from the *starting* Hessian, not the converged TS.
`ts_reduced.out` prints the OptTS starting Hessian before cycle 1 (energy −1076.104782 Eh): −313.30 and −18.65 cm⁻¹.
The final NumFreq, after `OPTIMIZATION RUN DONE` (energy −1076.104998 Eh, 612 displacements), lists **one**
imaginary mode, **−313.07 cm⁻¹**. `ts_frequencies_summary.txt` (and the "−313.30 cm⁻¹" in `BARRIER_FINAL.md`) quote
the starting block; the files still need correcting. The frame-820 TS is a first-order saddle within its 102-atom
region. (Full note: `05_qmmm/24_sp_barriers/SP_PLAN.txt`.)

---

### A8. The ensemble's fixed active list froze the first-shell waters  ☐

Every ensemble frame reused frame 820's 1959-atom active list (`15_active_region/active_atoms_R12.txt`; the same list
in every `reactant_opt.inp` and band `neb.inp`). Its 139 waters were chosen around frame 820's substrate. Measured on
the MD structures of the 30 reported frames (`12_frame_selection/frames/frame_*_CHA2.rst7`):

- the 139 listed waters lie at a median 39–45 Å from the substrate, none within 3.5 Å;
- 8–22 atoms within 3.5 Å of the substrate, and 22–46 within 5 Å, are **not** in the list (all of them water), so the
  first hydration shell was held at its MD positions in every reactant optimisation, NEB band, C5 run and C4 run;
- frame 820 itself: 7 of the 139 waters are within 3.5 Å; nothing within 5 Å is fixed.

In 10 of the 13 C4 runs assessed so far, the most-displaced atom is one of those distant waters (33–75 Å from the
substrate, 1.4–4.2 Å displacement). Hypothesis, not yet tested: this contributes to the C4 reactant-end energy falls.

**Fix:** a region chosen per frame by distance (whole residues and waters within 8 Å of the substrate, on that frame's
MD structure) — the stationary-point protocol of `05_qmmm/24_sp_barriers/SP_PLAN.txt`.

---

## B. Deliberate protocol decisions

### B1. Reactant-start sampling versus TS-restrained sampling  ☐

**What Claeyssens did.** Ran SCCDFTB/CHARMM22 QM/MM MD with chorismate
restrained near the TS (r = −0.3 Å), saved 16 structures from 60 ps at 4 ps
intervals after 500 ps equilibration, then generated each pathway by restrained
optimisation outward in both directions.

**What this work does.** Selects competent *reactant* frames from unrestrained
classical MD, optimises the reactant, scans forward to product, then runs
NEB-CI between the optimised endpoints.

**Why this matters.** In their scheme the protein relaxes around a TS-like
substrate throughout sampling, so the enzyme is already partly organised for the
TS and the barrier omits some reorganisation cost. In this work the protein is
equilibrated around a genuine Michaelis complex and the path pays for whatever
reorganisation is needed. That predicts a **higher** barrier here, which is what
is observed (16.00 versus 11.3).

**This is a candidate explanation for the entire discrepancy** and should be
tested rather than assumed.

**Options:**

- *Keep reactant-start, argue it is more physical.* The enzyme rests in the
  Michaelis complex between turnovers; reorganisation is part of the barrier.
  Free, but needs the argument made explicitly and the difference from
  Claeyssens acknowledged.
- *Add a TS-restrained set for comparison.* Would require QM/MM MD with the
  substrate restrained near the TS — a capability this workflow does not
  currently have — then paths from those structures. Substantial new work, but
  would settle the question and would be a genuine contribution: nobody appears
  to have compared the two sampling choices directly for this system.
- *Switch entirely to TS-restrained.* Discards the current ensemble and matches
  the literature protocol. Only worth it if the goal is reproduction rather than
  a defensible independent result.

**Recommendation:** keep reactant-start, state the reasoning, and note the
comparison as a limitation. Revisit only if the ensemble mean remains far from
the literature after A5 and A6 are closed.

### B2. Path method — this work is already better  ☐

Claeyssens used **adiabatic mapping**: restrained optimisation in steps along a
distinguished coordinate. That is path-dependent, can suffer hysteresis, and
does not locate a true saddle point. Their own earlier paper (Ranaghan 2004)
acknowledges "no configurational averaging is taken into account" as a
limitation of the approach.

This work uses NEB-CI followed by eigenvector-following TS optimisation, with
frequency verification and IRC connecting the intended basins. The Hessian
shows **two** imaginary modes, −313.30 and −18.65 cm⁻¹
(`05_qmmm/18c_reduced_region/ts_frequencies_summary.txt`); see the new item A7.
*Corrected 12 Oct 2026 (A7 resolution):* those two values are the starting Hessian's; the converged TS has one
imaginary mode, −313.07 cm⁻¹.

**Action:** none needed — but say so in the methods. This is an improvement over
the reference protocol and currently goes unclaimed.

### B3. Sampling window — this work is also better  ☐

Claeyssens sampled 16 structures from a **60 ps** window at 4 ps intervals.
This work draws 12 frames from **20 ns** at ~1,670 ps intervals — roughly 400×
better decorrelated.

**Action:** state it, and support it with A6 so the claim rests on a measured
autocorrelation time rather than on the spacing alone.

---

## C. Comparison and reference-state items

### C1. The comparison to experimental ΔH‡ is not like-for-like  ☐

+16.00 is a potential-energy barrier. The experimental 12.7 ± 0.4 is an
activation enthalpy including zero-point and thermal contributions. The
frame-820 frequencies already exist (612 displacements on each endpoint), so
this is arithmetic, not new computation.

Note Claeyssens' own position: they argue entropic, zero-point and thermal
contributions are small for this reaction and similar in both environments, so
potential-energy comparison is acceptable. Fine — but state it rather than
leaving the comparison implicit.

**Fix.** Compute ZPE and thermal corrections for frame 820 and report ΔH‡
alongside the potential-energy barrier.

### C2. The +17.47 reference state needs a diagnostic  ☐

The bare barrier uses CPCM at ε = 4 on enzyme-derived geometries. Two questions
are open: how much of the 17.47 is the continuum doing, and is the def2-SVP
result an artefact of having no diffuse functions for a dianion (vacuum HOMO is
+0.078 Eh, i.e. unbound).

**Fix.** Four single points — {vacuum, CPCM} × {def2-SVP, def2-SVPD} at reactant
and TS, reusing the committed geometries. Seconds each. If the vacuum barrier
moves substantially between bases while the CPCM barrier does not, that
demonstrates the continuum is doing necessary work and that a vacuum reference
would be unreliable.

### C3. Decide what "the Phase-1 barrier" is  ☐

The thesis must state, explicitly and once, whether the quoted enzyme barrier is
frame 820's +16.00 or the ensemble mean. Both are defensible; leaving it
ambiguous is not.

**Recommendation:** quote the ensemble mean ± sem as the barrier, with frame 820
named as the fully characterised member and its value given. This matches how
Claeyssens and Agbaglo report, and it is the honest presentation of what was
computed.


### C4. The reactant end of each NEB band is not its lowest point  ☐

In 39 of 44 final bands an image before the climbing image lies more than 0.5 kcal/mol
below image 0 (s18b_pipeline_check.py, section 8). The worst is frame 42436: image 4,
5.86 A along the band, -12.26 kcal/mol. Image 0 is exactly the optimised reactant (energies
agree to 0.0001 kcal/mol), and every tabulated barrier is measured from it. That reactant is
an unrestrained optimisation converged to ORCA's large-system thresholds (max gradient
1.0e-3, RMS 2.0e-4 Eh/bohr), looser than ORCA's default Normal criteria (3e-4, 1e-4).

**Diagnosis.** Between image 0 and the lowest pre-CI image the substrate barely moves:
QM-region RMSD median 0.097 A, max 0.209 A over the 39 frames; C4-O3 changes by at most
0.053 A. Yet those images lie 0.67-6.85 A along the band. ORCA's band distance is the
Cartesian norm over all 1959 active atoms: next to the climbing image it equals the
substrate-only distance between images, away from it it far exceeds it (checked on frames
20000, 36665 and 42436). The dip is the MM environment settling into a lower local minimum,
not the substrate. Upper bound on that motion: 0.015-0.155 A RMS per active atom (path
length / sqrt(1959); the straight-line displacement is smaller).

**Literature.**
- Claeyssens et al. (2011), this system's reference: their 16 enzyme pathways are plotted
  and averaged relative to the lowest point on the reactant side of each path. Unrestrained
  re-optimisation of the reactant from the lowest restrained structure gave very similar
  structures, with energy differences below 1 kcal/mol.
- Behrens & Hartke (2021), QM/MM GOCAT for KSI: with unfrozen alpha-carbons the path shows
  energy wells before and after the reaction from rearrangements in the MM subsystem only,
  and the barrier is almost unchanged when measured from the lowest point to the highest.
- Dittner & Hartke (2018, 2020): reactant, TS and product must stay stationary (gradient
  checks; tight relaxation of the end points); an intermediate minimum makes the effective
  barrier "maximum minus minimum"; the 2020 workflow ends with a tight NEB over all frames.
- Ryde (2016), citing Senn & Thiel (2009): the local-minima problem; remedies are to go
  forth and back between states until the energy differences are constant, to keep the
  relaxed MM region small (at the risk of missing dielectric relaxation), to use several
  snapshots, or to compute free energies.
- Ryde (2017): the exponential average is badly conditioned above about 7 kJ/mol of spread;
  the second-order cumulant approximation needs fewer energies (his Table 2); arithmetic
  averages are more stable but less accurate.

**What it does to the number.** Post-cut 30 frames: from image 0, 13.34 +- 4.29 (sample
sd) kcal/mol, 17.9 kJ/mol; from the lowest image at or before the climbing image,
16.69 +- 3.02, 12.6 kJ/mol. Mean shift +3.34, maximum +12.26. With image 0 as the reference,
the barrier variance splits 87.9% environment (stab_TS), 17.0% in vacuo, -4.9% covariance;
about half of that variance disappears under the lowest-point definition.

**Protocol (accepted 6 October 2026; run after C5).**
0. Which kind of dip: re-optimise image 0 itself to ORCA's Normal thresholds (TolMaxG 3e-4,
   TolRMSG 1e-4) for the five deepest-dip frames and two frames without a dip. Energy falling
   to within 1 kcal/mol of the dip means an incomplete optimisation; otherwise the dip is a
   separate local minimum.
1. Barrier from the lowest image at or before the climbing image to the climbing image.
2. Re-optimise the reactant without restraints from that image, to the same thresholds.
   Accept only if all three hold:
   - energy within 1 kcal/mol of the image (Claeyssens 2011);
   - substrate RMSD to its own MD frame, after superposition, at most 0.30 A (the original
     optimisation moved substrates by median 0.170, max 0.219 A);
   - active-region displacement from image 0 at most 0.20 A RMS per atom (the dips reach at
     most 0.155), with the largest single-atom displacement recorded.
3. Otherwise go forth and back (Ryde 2016): rerun NEB-CI from the re-optimised reactant.
   At most two cycles; a frame still failing is dropped and recorded with its numbers. If
   more than 3 of the 30 frames are dropped, stop and revisit the protocol.
4. Report the arithmetic mean +- sem as the result, with the image-0 numbers shown once
   alongside. Report the cumulant estimate with Ryde's (2017) Table 2 requirement: at
   17.9 kJ/mol it needs 66-83 energies for +-20 kJ/mol and gives a negative barrier
   (-1.6 to -2.1 kcal/mol); at 12.6 kJ/mol 30 energies reach +-20 kJ/mol (18-24 needed)
   but not +-10 kJ/mol (68-102 needed).
5. Sensitivity (Behrens & Hartke 2021; Ryde 2016): repeat 2-3 frames with the outer active
   region frozen; the barrier measured from the lowest point to the highest should hold.
6. Downstream: every frame whose reactant changes goes through the in vacuo single points,
   the s16 alignment, grid_v2, A_v2, s17 and the designs again, and the barrier statistics
   (mean, spread, stab_TS, variance split, regression) are recomputed. Methods states that
   the barrier definition was settled by this audit and shows both definitions once.
Item C3's quoted barrier and its uncertainty depend on this.

### C5. Twenty-two barriers come from a loosely converged NEB stage  ☐

Standard: every barrier converged to within 0.1 kcal/mol, with the same criteria for every
frame. ORCA's manual gives 5e-4 Eh/bohr on the climbing image as typically acceptable for
convergence to the saddle point; NEB-TS instead halts the band once the climbing image meets
a looser tolerance and hands over to the TS optimisation. Every NEB-TS run here (the 14
pilot frames and 20000, 21634, 23268, 24883, 26495, 33320, 34991, 43738) took its barrier
from that halted band: climbing-image threshold 2.0e-3, regular images 2.0e-2 Eh/bohr,
against 5.0e-4 and 5.0e-3 for NEB-CI.

**Evidence (committed outputs).**
- Final climbing-image force: NEB-TS median 1.48e-3 (0.90-1.94e-3); NEB-CI median 4.1e-4.
- NEB-CI logs: the barrier at the first iteration that met the looser max-force criteria
  fell by the end in all 22 frames: median 0.38, mean 0.58, range 0.19-4.95 kcal/mol (RMS
  forces are not logged, so that iteration is approximate). Over 617 logged iterations, a
  climbing-image force of 1-2e-3 left the barrier above its final value by median 0.22,
  mean 0.72, max 5.4; at 3-5e-4, by median 0.024. Over their last 5 iterations NEB-CI
  barriers vary by median 0.040, max 0.084 kcal/mol.
- The interrupted TS optimisations of the eight post-cut NEB-TS frames had already lowered
  the energy 0.19-0.84 kcal/mol below the climbing image when they were stopped.
- Climbing-image geometry, loose against final (NEB-CI): RMSD median 0.021, max 0.032 A;
  C4-O3 within 0.090 A, C1-C6 within 0.097 A.
- Resolution is not the issue: 05_qmmm/nimg_test (16 against 8 images) agrees to 0.037.
- The force columns of these QM/MM path summaries are near-constant across images and are
  not convergence evidence; use the convergence table and neb.NEB.log.

**Fix.** Restart NEB-CI for the eight post-cut NEB-TS frames from their neb_MEP.allxyz
(Restart_ALLXYZFile) and converge to the NEB-CI defaults. Pass: final thresholds met;
barrier within 0.1 kcal/mol over the last 5 iterations; expected drop 0.2-0.8 kcal/mol, and
a drop above 2 kcal/mol is inspected for environment rearrangement (C4) before it is
accepted; climbing image within about 0.05 A RMSD of the loose one. Then regenerate those
frames' in vacuo TS single points and their A_v2 columns. The pilot frames are not reported
and need nothing.

---

## D. Suggested order

1. **A2** regenerate and commit the selection log — minutes, no dependencies
2. **A6** autocorrelation analysis — one script, needed for the error bar
3. **A1** verify the NAC criterion against Hur & Bruice
4. **C2** vacuum/def2-SVPD diagnostic — seconds of compute
5. *wait for the five NEB barriers*
6. **A5** decide on running the remaining six frames, based on the spread
7. **A4** decide whether a median frame needs full characterisation
8. **C1** ZPE and thermal correction
9. **A3, B1, B2, B3, C3** — write the decisions into the methods

Items 1–4 can all proceed while the current jobs run.
