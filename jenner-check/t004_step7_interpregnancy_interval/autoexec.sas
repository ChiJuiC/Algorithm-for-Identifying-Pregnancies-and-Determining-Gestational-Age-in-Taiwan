/* cap input rows for the captured run */
options obs=100;

/* in.* stands in for the pipeline's "in" libname (&ROUTE.\01_in on the author's
   machine); out.* is defined in the driving script too, in script.sas here. */
libname in "%sysfunc(pathname(work))";

/* --- begin: verbatim %STEP7 macro definition, copied from sas_macros/STEP7.sas --- */
/****************************************************************************************************** 
			 						Step 7 Check Interpregnancy Intervals For Plausibility
	
	The interpregnancy interval  longer than 28 days is consider plausible.
	We keep women without non-plausible pregnancies 
	and pregnancis with CRITERIA3 =1 regardless whether the woman has any non-plausible intervals.
	Then we calculate the gravidity and fetal number again.

	out.pregnancy_cohort
		
******************************************************************************************************/
%macro STEP7;
proc sort data= in.validGA; by ID Preg_No fetal_no; run;

data out2;
	set in.validGA;
		format PREV_END yymmdd10.;
		by ID Preg_No;
		retain PREV_END;
		if first.Preg_No then PREV_END = lag(END);
		if ID ne lag(ID) then PREV_END =.;
run;

/* identify if the previous record's date of delivery and the next record's last menstrual period (LMP) are more than 28 days apart (valid = 1) */
data out3;
	set out2;
    format diff 8.;
	valid=0;
	if PREV_END=. then  valid = 1 ; 
    else if not missing(PREV_END) then do;
		diff = intck('day', PREV_END, LMP);
		if diff > 28 then valid = 1 ; 
	end;
run;

/* identify individuals that ever have previous record's date of delivery and the next record's last menstrual period (LMP) are less than and equal to 28 days apart (valid = 0) */
proc sql;
    create table out4 as
    select *, 
           case when min(valid) = 0 then 0 
                else 1 
           end as keep
    from out3
    group by ID
    order by ID, LMP;
quit;

proc sql; 
	create table out4_1 as 
	select *, max(criteria3) as C3byPreg
	from out4
	group by ID, preg_no
	order by ID, PREG_NO, FETAL_NO;
quit;

data out5;
	set out4_1;
	if keep =1 or (keep = 0 and C3byPreg = 1);
run; 

/*gravidity and fetus number */
proc sort data=out5  (drop=PREG_NO);
	by ID LMP FETAL_NO;
run;

data out6;
	retain ID PREG_NO ;
	set out5  ;
	by ID;
	retain PREG_NO   group_start;
	if first.ID then do ;
		PREG_NO=1;
		group_start=LMP;  
	end;
	else do;
		if (LMP-group_start) <=28 then do;
		end;
		else do;
			preg_no =preg_no+1;
			group_start=LMP; 
		end;
	end;
	drop group_start ;
run;

data out.pregnancy_cohort;
	retain ID PREG_NO FETUS  FETAL_NO LMP END OUTCOME BDOB GA    DEL_NO DELORDER   BIRTH_M ;
	set out6;
	format BDOB BIRTH_M yymmdd10.;
	BIRTH_M = mdy(input(substr(BIRTH_YM_M,5,2), 2.),01, input(substr(BIRTH_YM_M,1,4),4.));
	keep ID PREG_NO FETUS  FETAL_NO LMP END OUTCOME BDOB GA DEL_NO DELORDER   BIRTH_M FETUS_birth;
run;

proc sort data=out.pregnancy_cohort;
	by ID preg_no fetal_no;
run;

%mend;
/* --- end: verbatim %STEP7 macro definition --- */

/* Mock in.validGA: the GA-plausibility-filtered, gravidity-numbered table STEP5/
   STEP6 would normally build. Column shape matches exactly what %STEP7 reads
   (line 16), plus the BIRTH_YM_M field the final data step formats into BIRTH_M.
   W0001: two pregnancies with END-to-LMP gap of 9 days (<=28, implausible, not
   BRD-confirmed) -> both records for W0001 are dropped.
   W0002, W0003: single, isolated pregnancies -> kept. */
data in.validGA;
	length ID $10 OUTCOME $8 DEL_NO $2 DELORDER $2 SEX $1 BIRTH_YM_M $6;
	format LMP END BDOB yymmdd10.;
	input ID $ PREG_NO FETAL_NO LMP :yymmdd10. END :yymmdd10. OUTCOME $ BDOB :yymmdd10. GA
		  DEL_NO $ DELORDER $ SEX $ WEIGHT BIRTH_YM_M $ FETUS FETUS_birth criteria3;
	datalines;
W0001 1 1 2018-11-18 2019-08-16 LB 2019-08-16 39 01 1 F 3120 10908 1 1 1
W0001 2 1 2019-08-25 2020-05-30 LB 2020-05-30 39 01 1 M 3200 10905 1 1 0
W0002 1 1 2021-04-25 2022-01-21 LB 2022-01-21 39 01 1 M 3300 11101 1 1 1
W0003 1 1 2019-11-06 2020-02-01 SA 2020-02-01 12 . . . . . 1 . 0
;
run;
