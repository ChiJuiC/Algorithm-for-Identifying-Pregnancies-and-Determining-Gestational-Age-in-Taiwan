/* Adapted from sas_macros/STEP1.sas (the %ANTENATAL_VISIT macro, verbatim) in
   ChiJuiC/Algorithm-for-Identifying-Pregnancies-and-Determining-Gestational-Age-in-Taiwan.

   Taiwan's NHI order-code scheme for antenatal-visit billing changed more than once
   (a 1995-03-01 scheme, a 2001-06-01 scan-code addition, a 2021-07-01 revision, and a
   2022-01-01 revision), and the same order code means a different nominal
   gestational week depending on which scheme was in force when the visit happened.
   %ANTENATAL_VISIT is the author's lookup table for that: for each order code plus the
   date window it was issued in, it derives ORDER_WK (the nominal GA in weeks the visit
   corresponds to, per NHI documentation) and Preg_start (the implied LMP date), and
   separately flags first-trimester ultrasound (ult=1) and second-trimester anatomic
   scan (scan=1) visits, which the pipeline's GA hierarchy (STEP3) ranks above every
   other GA source.

   Upstream builds in.antenatal in STEP1's %INPATIENT/%OUTPATIENT from real NHIRD
   claims (via the ORDER_GA codebook list and the I:\1 DATA extracts), which don't
   exist outside the author's environment. This bundle mocks in.antenatal directly
   with the exact column shape %ANTENATAL_VISIT reads (ID, event_time,
   outcome_antenatal), covering one visit in each of the four date/code regimes the
   macro distinguishes -- including an ultrasound code under the 2022+ scheme and a
   scan code under the pre-2021 scheme -- so every regime branch the author wrote
   produces a different, checkable ORDER_WK. The macro body is untouched. */

%ANTENATAL_VISIT;

proc print data=in.antenatal noobs;
	title "Antenatal visits mapped to nominal gestational week (in.antenatal)";
	format Preg_start yymmdd10.;
	var ID event_time outcome_antenatal ult scan ORDER_WK Preg_start;
run;
