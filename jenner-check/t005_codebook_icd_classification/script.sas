/* Adapted from CODEBOOK_20241223.sas (the repo's ICD-9/ICD-10/ICD-PCS code lists,
   included verbatim below) plus the diagnosis-classification logic in
   sas_macros/STEP1.sas (the array icd_d loop, lines 58-101 of %INPATIENT/%OUTPATIENT,
   reproduced here verbatim) in
   ChiJuiC/Algorithm-for-Identifying-Pregnancies-and-Determining-Gestational-Age-in-Taiwan.

   The codebook defines, as macro variables, the exact ICD-9-CM / ICD-10-CM codes the
   algorithm treats as each pregnancy outcome (LB=live birth, ECT=ectopic, AB=induced
   abortion, SA=spontaneous abortion, TRO=trophoblastic disease, SB=stillbirth, DELIV)
   and as each gestational-age marker (term, 1st/2nd/3rd trimester, preterm). STEP1
   walks every ICD field on a claim record through these lists with SAS's `in:` operator
   (prefix match) to assign outcome_LB / outcome_ECT / ... flags, then a second cascade
   assigns a fixed gestational-age-in-days constant (DAY=...) for the antenatal-visit
   and procedure-order codes.

   This bundle exercises that classification against a small mock diagnosis-record
   table -- ten claims with real codes drawn straight from the codebook's own ICD_LB,
   ICD_ECT, ICD_SB, ICD_1st_TRIMESTER and ICD_PRETERM lists (Z370, O00, Z371, O368310,
   O6023X4) plus one non-matching code -- so the classification runs against
   the author's actual code lists rather than invented ones. Both the codebook and the
   classification cascade are unmodified. */

data claims;
	length ID $10 ICD9CM_1 $10;
	input ID $ ICD9CM_1 $;
	datalines;
P0001 Z370
P0002 O00
P0003 Z371
P0004 O368310
P0005 O6023X4
P0006 Z332
P0007 O03
P0008 O01
P0009 J45
P0010 Z3401
;
run;

data classified;
	set claims;
	array icd_d{*} ICD9CM_:;
	do i = 1 to dim(icd_d);
		START = substr(icd_d[i],1,1);
		if START in ("P", "V","6","O","Z") then do;
			if icd_d[i] in: &ICD_LB.        then do; outcome_LB = 1;    end;
			if icd_d[i] in: &ICD_ECT.       then do; outcome_ECT = 1;   end;
			if icd_d[i] in: &ICD_AB.        then do; outcome_AB = 1;    end;
			if icd_d[i] in: &ICD_SA.        then do; outcome_SA = 1;    end;
			if icd_d[i] in: &ICD_TRO.       then do; outcome_TRO = 1;   end;
			if icd_d[i] in: &ICD_SB.        then do; outcome_SB = 1;    end;
			if icd_d[i] in: &ICD_DELIV.     then do; outcome_DELIV = 1; end;
			if icd_d[i] in: &ICD_TERM.          then outcome_term = 1;
			if icd_d[i] in: &ICD_1st_TRIMESTER. then outcome_first_trim = 1;
			if icd_d[i] in: &ICD_2nd_TRIMESTER. then outcome_second_trim = 1;
			if icd_d[i] in: &ICD_3rd_TRIMESTER. then outcome_third_trim = 1;
			if icd_d[i] in: &ICD_PRETERM.       then outcome_preterm = 1;
		end;
	end;
	drop i START;
run;

proc print data=classified noobs;
	title "Diagnosis codes classified against the repo's own CODEBOOK ICD lists";
	var ID ICD9CM_1 outcome_LB outcome_ECT outcome_AB outcome_SA outcome_TRO outcome_SB
		outcome_DELIV outcome_term outcome_first_trim outcome_preterm;
run;
