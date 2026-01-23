/*
Goal: 
To identify pregnancy cohort from NHIRD

Result datasets:
out.pregnancy_cohort

Output XLSX. :
NA

Rationale:
Sep  0 ................... Assign the Datasources and Study Period, Read the CodeBook and Macros
Step 1 ................... Retrieve and Define Outcomes
Step 2 ................... Deduplicate Outcomes by Temporal and Categorical Rules
Step 3 ................... Assign Gestational Week
Step 4 ................... Harmonize Outcomes with priority to BRD
Step 5 ................... Determine Gravidity and Fetal Number
Step 6 ................... Check GA Plausibility
Step 7 ................... Check Interpregnancy Intervals for Plausibility
Step 8 ................... Output Result into Excel
*/


/******************************************************************************************************
				 Step 0 Assign the Datasources and Study Period, Read the CodeBook and Macros

	Check directory and macro  
******************************************************************************************************/ 
/*data source*/
libname data 'I:\1 DATA'; /*will need: TO and TE datasets*/
libname sex 'I:\2 USER\00_SEX YOB OUTDATE'; /*to get the calibrated gender*/

%let ROUTE=D:\i84064025\Desktop\try; /*Please assign the main folder pathway here*/

/*In the main folder, there should be 4 sub-folders:  01_in, 02_temp, 03_out, sas_macros
if  not, this macro will generate them.
In the  folder sas_macros, there should be 6 macro: STEP1-STEP5 and STEP7-STEP8
if not, please save them into the folder */
%macro CHECK_DIRs; 
    %local i folder fullpath rc;

    /* Phase 1: Check and create the four required subfolders */
    %let folder_list = 01_in 02_temp 03_out sas_macros;

    %do i = 1 %to 4;
        %let folder   = %scan(&folder_list, &i, %str( ));
        %let fullpath = &ROUTE.\&folder;

        /* FILEEXIST returns 1 if the path (file or directory) exists */
        %if %sysfunc(fileexist(&fullpath)) = 0 %then %do;
            /* Create the directory under &ROUTE if it does not exist */
            %let rc = %sysfunc(dcreate(&folder, &ROUTE));
            %put NOTE: Directory "&fullpath" did not exist. Created (RC=&rc).;
        %end;
        %else %do;
            %put NOTE: Directory "&fullpath" already exists.;
        %end;
    %end;

    /* Phase 2: If sas_macros exists, check for required SAS code files */
    %let macro_folder = &ROUTE.\sas_macros;
    %if %sysfunc(fileexist(&macro_folder)) %then %do;
        /* List of required .sas files */
        %let need_files = STEP1.sas STEP2.sas STEP3.sas STEP4.sas STEP5.sas STEP7.sas STEP8.sas;
        %let missing    =;

        /* Iterate through each required file and test for existence */
        %do i = 1 %to 7;
            %let thisfile = %scan(&need_files, &i, %str( ));
            %if %sysfunc(fileexist(&macro_folder.\&thisfile)) = 0 %then %do;
                /* Accumulate missing filenames */
                %let missing = &missing &thisfile;
            %end;
        %end;

        /* If any files are missing, print an ERROR message */
        %if %length(&missing) > 0 %then %do;
            %let missing = %sysfunc(compbl(&missing)); /* Remove extra blanks */
            %put ERROR: Please save the SAS macro "&missing" into the directory sas_macros;
        %end;
        %else %do;
            %put NOTE: All required SAS code files are present in "&macro_folder". Please continue;
        %end;
    %end;
    %else %do;
        /* This should not occur, since sas_macros is created above if missing */
        %put ERROR: Directory "&macro_folder" does not exist; cannot check SAS code files.;
    %end;
%mend;
%CHECK_DIRs;

/*newly created*/
libname outcome "&ROUTE.\02_temp";
libname in "&ROUTE.\01_in";
libname out "&ROUTE.\03_out";

/*read in macro*/
%include "&ROUTE.\sas_macros\STEP1.sas";
%include "&ROUTE.\sas_macros\STEP2.sas";
%include "&ROUTE.\sas_macros\STEP3.sas";
%include "&ROUTE.\sas_macros\STEP4.sas";
%include "&ROUTE.\sas_macros\STEP5.sas";
%include "&ROUTE.\sas_macros\STEP7.sas";
%include "&ROUTE.\sas_macros\STEP8.sas";

/*In the  folder sas_macros, there should be 6 macro: STEP1-STEP5 and STEP7-8
if not, please save them into the folder and run the above "read in macro" part again*/
%macro CHECK_MACRO;
  proc sql noprint;
    select upcase(objname)
      into :EXIST_LIST separated by ' '
    from dictionary.catalogs
    where libname = 'WORK'
      and memname = 'SASMACR'
      and objtype = 'MACRO';
  quit;

  %let need_macros = INPATIENT OUTPATIENT BIRTH CLEAN ANTENATAL_VISIT STEP2 STEP3 STEP4 STEP5 STEP7  Tabulate_ALG_GA Tabulate_ALGxBirth  Tabulate_ValidGA Tabulate_Flow  Tabulate_Final OUTPUT_EXCEL;
  %local i thisname;
  %do i = 1 %to %sysfunc(countw(&need_macros, %str( )));
    %let thisname = %upcase(%scan(&need_macros, &i, %str( )));
    %if %index(&EXIST_LIST, &thisname) = 0 %then %do;
      %put ERROR: Please save the macro into the folder: sas_macros and read in macro "&thisname";
    %end;
    %else %do;
      %put NOTE: Macro "&thisname" exists in WORK.SASMACR.;
    %end;
  %end;
%mend ; 
%CHECK_MACRO;

/*study period*/
%let bb=105;
%let ee=111;

/*
proc printto log="I:\2 USER\GVDN\09_BRMN\cohort\04_log\01_outpatient.txt" new;
run;
proc printto;
run;
*/

/******************************************************************************************************
													 Step 1 RETRIEVE AND DEFINE OUTCOMES

	Extract records from source data (diagnosis code and BRD), including pregnancy outcomes and data needed for GA calculation.
	Here we only restrict to women 

	Pregnancy outcomes: in.LB in.ECT in.AB in.SA in.TRO in.SB in.DELIV 
	GA calculation: in.first_trim in.second_trim in.third_trim in.preterm in.antenatal in.criteria2
******************************************************************************************************/ data;run;


data in.women;/* restrict to women */
	set sex.sexyob; 
	if sex=2;
run;
%INPATIENT(&bb, &ee);

%OUTPATIENT(&bb, &ee);

%BIRTH (&bb., &ee.);

data in.LB in.ECT in.AB in.SA in.TRO in.SB in.DELIV in.term in.first_trim in.second_trim in.third_trim in.preterm in.antenatal in.criteria2;
	set outcome.in_outcome&bb.-outcome.in_outcome&ee.
		outcome.out_outcome&bb.-outcome.out_outcome&ee.;

	if outcome_LB = 1 then output in.LB;
	if outcome_ECT = 1 then output in.ECT;
	if outcome_AB = 1 then output in.AB;
	if outcome_SA = 1 then output in.SA;
	if outcome_TRO = 1 then output in.TRO;
	if outcome_SB = 1 then output in.SB;
	if outcome_DELIV = 1 then output in.DELIV;
	if outcome_term = 1 then output in.term;
	if outcome_first_trim = 1 then output in.first_trim;
	if outcome_second_trim = 1 then output in.second_trim;
	if outcome_third_trim = 1 then output in.third_trim;
	if outcome_preterm = 1 then output in.preterm;
	if outcome_v = 1 then output in.antenatal;
	if outcome_criteria2 = 1 then output in.criteria2;
run;

data LB SB SA;
	set in.birth;
	event_time =DOB;
	if birth_out="LB" then outcome_LB = 1;
	else if  birth_out="SB" then outcome_SB = 1;
	else if  birth_out="SA" then outcome_SA = 1;
	keep ID event_time outcome:;

	if  outcome_LB = 1 then output LB;
	else if outcome_SB = 1 then output SB;
	else if outcome_SA = 1 then output SA;
run;

data in.LB;
	set in.LB LB;
run;
data in.SB;
	set in.SB SB;
run;
data in.SA;
	set in.SA SA;
run;

%CLEAN(LB); %CLEAN(ECT); %CLEAN(AB); %CLEAN(SA); %CLEAN(TRO); %CLEAN(SB); %CLEAN(DELIV); 
%CLEAN(term); %CLEAN(first_trim); %CLEAN(second_trim); %CLEAN(third_trim); %CLEAN(preterm); %CLEAN(antenatal); %CLEAN(criteria2);

%ANTENATAL_VISIT;

/****************************************************************************************************** 
						Step 2 Deduplicate Outcomes by Temporal and Categorical Rules

	Sort and filter outcomes by clinical priority and time proximity to retain one representative record.
	Prioritize as: LB -- SB -- DELIV -- TRO -- ECT -- SA -- AB, each STEP will be repeated until count is steady
	Repeat times will be print in log.

	final result: in.birth_7AB
******************************************************************************************************/ 
%STEP2;
/*
				%
AB			5.94
DELIV		2.26
ECT			6.56
LB			65.79
SA			17.94
SB			 1.26
TRO			0.25
				100 (=1827321)

*/
/****************************************************************************************************** 
																 Step 3 Assign Gestational Week

	Estimate gestational week on a hierarchial base then define the LMP:
	ultrasound > anatomic scan > term > antenatal visit > first_trim > second_trim > third_trim > preterm 

	We also label wich STEP the GA is assigned.
	in.preg_start 
******************************************************************************************************/
%STEP3;
data STEPcount;
	set in.preg_Start;
	if STEP=. then STEP=99;
run;
proc freq data=STEPcount;
	table STEP*outcome /nopercent nocol;
run;


/****************************************************************************************************** 
													Step 4 Harmonize Outcomes with Priority to BRD

	Outcomes are linked to the birth reporting database (BRD). Pregnancies are matched by EOPE and outcome type. 
	For conflicting records within the same pregnancy, BRD data is prioritized (CRITERIA3).
	If no BRD record exists, the original GA is used (CRITERIA1 &5); 
	if unavailable, GA is imputed based on outcome type (CRITERIA2.
	Erroneous records introduced during data linkage will be removed. (CRITERIA4)
	
	in.final
******************************************************************************************************/
%STEP4;


/****************************************************************************************************** 
													Step 5 Determine Gravidity and Fetal Number
	
	If LMP date difference between two fetus <= 28 we considere them belong to the same pregnancy.
	A new LMP is assigned:
		if there is one fetus with criteria3, then we use the CRITERIA3 baby's LMP
		else we use the earlist LMP for the pregnancy.
	GA is calculated again based on new LMP.
													
	in.LMP 
		PREG_NO:  GRAVIDITY, 
		FETUS: total fetus number within the same pregnancy
		FETAL_NO: order of the fetus (by EOPE) 
******************************************************************************************************/
%STEP5;
/****************************************************************************************************** 
												Step 6  Check GA Plausibility		
	
	For LB, SB, DELIV, plausiblie GA is between 20 and 45 week
	For other outcomes, plausible GA is under 20 week
	Then we calculate the 	gravidity and fetal number again.

	in.valid_GA
******************************************************************************************************/ data;run;
data validGA nonvalidGA;
	set in.LMP;

	if (OUTCOME in ('LB', 'SB', 'DELIV') and 20 <=GA <=45) then validGA=1;
     else if (OUTCOME  in ('SA', 'TRO', 'ECT', 'AB') and 	0 <=GA <20) then validGA=1;
	
	 if validGA=1 then output validGA; 
	else output nonvalidGA; /*DELIV:82.87%; LB:0*/
run;

data nonvalid_c3;
	set nonvalidGA;
	if criteria3 =1;
run; /*0*/


/*Determine Gravidity and Fetal Number again*/
proc sort data=validGA (drop=PREG_NO FETAL_NO FETUS);
	by ID LMP BDOB;
run;
data FETUSno;
	retain ID PREG_NO FETAL_NO;
	set validGA  ;
	by ID;
	retain PREG_NO FETAL_NO  group_start;
	if first.ID then do ;
		PREG_NO=1;
		FETAL_NO=1;
		group_start=LMP;  
	end;
	else do;
		if (LMP-group_start) <=28 then do;
			fetal_no=fetal_no+1;
		end;
		else do;
			preg_no =preg_no+1;
			fetal_no=1;
			group_start=LMP; 
		end;
	end;
	drop group_start  validGA;
run;

proc sql;
	create table in.validGA as 
	select *, max(fetal_no) as FETUS, max(input(del_no,1.)) as FETUS_birth
	from FETUSNO
	group by ID , PREG_NO
	order by FETUS desc, ID, PREG_NO, FETAL_NO;
quit;
/****************************************************************************************************** 
			 						Step 7 Check Interpregnancy Intervals For Plausibility
	
	The interpregnancy interval  longer than 28 days is consider plausible.
	We keep women without non-plausible pregnancies 
	and pregnancis with CRITERIA3 =1 regardless whether the woman has any non-plausible intervals.
	Then we calculate the gravidity and fetal number again.

	out.pregnancy_cohort
		
******************************************************************************************************/
%STEP7;

proc freq data=out.pregnancy_cohort;
	table  outcome;
run;
/*
 2016-2022:
OUTCOME        	%       	 
AB             			5.54 
DELIV 	 				1.45
ECT 		 				4.85
LB 						70.42
SA						16.39
SB						1.14 
TRO 					0.20 
					    	100
*/

/****************************************************************************************************** 
			 													Step 8 Output Result into Excel
	
	output: Pregnancy_dataperiod_date.xlsx in the main folder
		
******************************************************************************************************/
%Tabulate_ALG_GA; /*generate work.freq_table_with_pct*/
%Tabulate_ALGxBirth; /*generate work.freq_table_with_pct_2*/
%Tabulate_ValidGA;  /*generate work.Valid_GA*/
%Tabulate_Flow; /*generate work.flow*/
%Tabulate_Final; /*generate work.fetal_outcomes_table*/

%OUTPUT_EXCEL;

