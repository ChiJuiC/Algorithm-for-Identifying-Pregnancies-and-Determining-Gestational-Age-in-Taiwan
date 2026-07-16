/* Adapted from sas_macros/STEP7.sas (the %STEP7 macro, verbatim) in
   ChiJuiC/Algorithm-for-Identifying-Pregnancies-and-Determining-Gestational-Age-in-Taiwan.

   %STEP7 is the final plausibility filter of the pipeline. For each woman it looks at
   the gap between one pregnancy's end date (END) and the next pregnancy's LMP: a gap
   of 28 days or less is clinically implausible (you can't conceive again 28 days after
   delivering), so that woman is dropped entirely from the cohort -- UNLESS the flagged
   pregnancy is itself BRD-confirmed (CRITERIA3=1), in which case she's kept regardless.
   Gravidity (PREG_NO) is then recomputed on the surviving records and the result is
   written to out.pregnancy_cohort, the algorithm's final deliverable.

   Upstream builds in.validGA in the step just before this one (GA-plausibility
   filtering + gravidity numbering) from the full NHIRD-derived pipeline. This bundle
   mocks in.validGA directly with the exact column shape %STEP7 reads (ID, PREG_NO,
   FETAL_NO, LMP, END, OUTCOME, BDOB, GA, criteria3, plus the BRD fields it carries
   through), covering one woman with two pregnancies 9 days apart (implausible, and
   not BRD-confirmed -> dropped) and two women with normally spaced, plausible
   pregnancies (kept). The macro body is untouched. */

libname out "%sysfunc(pathname(work))";

%STEP7;

proc print data=out.pregnancy_cohort noobs;
	title "Final pregnancy cohort after interpregnancy-interval check (out.pregnancy_cohort)";
run;
