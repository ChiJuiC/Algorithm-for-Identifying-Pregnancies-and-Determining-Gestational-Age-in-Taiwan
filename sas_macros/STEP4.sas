
/****************************************************************************************************** 
													Step 4 Harmonize Outcomes with Priority to BRD

	Outcomes are linked to the birth reporting database (BRD). Pregnancies are matched by EOPE and outcome type. 
	For conflicting records within the same pregnancy, BRD data is prioritized (CRITERIA3).
	If no BRD record exists, the original GA is used (CRITERIA1 &5); 
	if unavailable, GA is imputed based on outcome type (CRITERIA2.
	Erroneous records introduced during data linkage will be removed. (CRITERIA4)
	
	in.final
******************************************************************************************************/
%macro STEP4;
proc sql;  /* merge Algorithm_ICD and birth certificate databases */
	create table in.Algorithm_Birth1 as
	select 
		a.ID,a.outcome as  Algorithm_OUT, a.event_time as Algorithm_BDOB, a.preg_start as Algorithm_START,  a.GA as Algorithm_GA, a.step as Algorithm_step,
		b.BIRTH_OUT, b.DOB as BIRTH_BDOB, (b.DOB-b.WEEK*7) as BIRTH_START, b.WEEK as BIRTH_GA, b.DEL_NO, b.DELORDER, b.SEX, b.WEIGHT, b.BIRTH_YM_M,

		case when Algorithm_BDOB <=BIRTH_BDOB then 'A_B' else 'B_A' end as ORDER, 
		case when Algorithm_BDOB <=BIRTH_BDOB then catx('_', Algorithm_OUT, BIRTH_OUT) else catx('_', BIRTH_OUT, Algorithm_OUT) end as O_O,
		abs(Algorithm_BDOB - BIRTH_BDOB) as BDOB_Diff
		
	from in.preg_start as a 
	left join in.BIRTH as b 
	on a.ID=b.ID
	where a.ID ne "";
quit; 

/* define threshold */
data in.Algorithm_Birth2; 
	set in.Algorithm_Birth1;
	length BDOB_Threshold 8;

	if O_O in ('LB_LB', 'SB_LB', 'DELIV_LB') then
		BDOB_Threshold=182;
	else if O_O in ('LB_SB', 'SB_SB', 'DELIV_SB', 'LB_DELIV', 'SB_DELIV', 
		'DELIV_DELIV', 'TRO_LB', 'AB_LB', 'SA_LB', 'ECT_LB') then
			BDOB_Threshold=168;
	else if O_O in ('TRO_SB', 'TRO_DELIV', 'ECT_SB', 'ECT_DELIV', 'AB_SB', 
		'AB_DELIV', 'SA_SB', 'SA_DELIV') then
			BDOB_Threshold=154;
	else if O_O in ('LB_TRO', 'SB_TRO', 'DELIV_TRO', 'LB_ECT', 'SB_ECT', 
		'DELIV_ECT', 'LB_AB', 'SB_AB', 'DELIV_AB') then
			BDOB_Threshold=70;
	else if O_O in ('TRO_TRO', 'TRO_ECT', 'TRO_AB', 'TRO_SA', 'ECT_TRO', 
		'ECT_ECT', 'ECT_AB', 'ECT_SA', 'AB_TRO', 'AB_ECT', 'AB_AB', 'AB_SA', 
		'SA_TRO', 'SA_ECT', 'SA_AB', 'LB_SA', 'SB_SA', 'DELIV_SA') then
			BDOB_Threshold=56;
	else if O_O in ('TRO_SA', 'ECT_SA', 'AB_SA', 'SA_SA') then
		BDOB_Threshold=42;
	else
		BDOB_Threshold=.;
run;

/* define criteria1, criteria2 and criteria3 */
data in.Algorithm_Birth3;
	set in.Algorithm_Birth2;

	if BIRTH_OUT = "" then do;
		ORDER="";
		O_O="";
	end;

	if missing(BIRTH_OUT) then do;
		if not missing(ALGORITHM_GA) then
			criteria1=1;
		else
			criteria2=1;
	end;
	else do;
		if BDOB_Diff <= BDOB_Threshold then criteria3=1;
	end;
run;

proc sort data=in.Algorithm_Birth3;
    by ID Algorithm_BDOB Algorithm_OUT  Algorithm_START Algorithm_GA Algorithm_step;
run;

/* identify those records with criteria3 = 1 (in BCA) */
proc sql;
	create table criteria3_records as 
	select distinct ID, Algorithm_BDOB, Algorithm_OUT, Algorithm_START, Algorithm_GA
	from in.Algorithm_Birth3
	where criteria3=1;
quit; 
%macro check_criteria3_records;
    %let dsid = %sysfunc(open(criteria3_records));
    %if &dsid %then %do;
        %let nobs = %sysfunc(attrn(&dsid, nobs));
        %let rc = %sysfunc(close(&dsid));
    %end;
	%if &nobs > 0 %then %do;
/* define criteria4 and criteria5 */
        data in.Algorithm_Birth4;
            merge in.Algorithm_Birth3 (in=a) criteria3_records (in=b);
            by ID Algorithm_BDOB Algorithm_OUT Algorithm_BDOB Algorithm_START Algorithm_GA;
			if a then do;
                if criteria1 = . and criteria2 = . and criteria3 = . then do;
                    if b then criteria4 = 1;
                    else criteria5 = 1;
                end;
			end;
        run;
	%end;
	%else %do;
        data in.Algorithm_Birth4;
			set in.Algorithm_Birth3;
			if criteria1 = . and criteria2 = . and criteria3 = . then do;
				criteria4 = .;
				criteria5 = 1;
			end;
		run; /**/
	%end;
%mend;
%check_criteria3_records;

proc sort data= in.Algorithm_Birth4 nodup; by ID Algorithm_BDOB Algorithm_OUT  Algorithm_START Algorithm_GA; run;

/*  identify those records with criteria2 */
data criteria2 other;
	set in.Algorithm_Birth4;
	format FINAL_OUT $8. FINAL_BDOB FINAL_START yymmdd10. ;
	
	FINAL_OUT = "";
	FINAL_BDOB = .; 
	FINAL_START = .;
	FINAL_GA = .;
	
	if criteria2=1 then output criteria2; 
	else output other; 
run;

data criteria2;
	set criteria2;
	format preg_win yymmdd10.;
	if Algorithm_OUT in ("LB", "SB","DELIV") then preg_win=Algorithm_BDOB-301;
	else if Algorithm_OUT ="SA"  then preg_win=Algorithm_BDOB-133;
	else if Algorithm_OUT ="TRO"  then preg_win=Algorithm_BDOB-112;
	else if Algorithm_OUT ="ECT"  then preg_win=Algorithm_BDOB-84;
	else if Algorithm_OUT ="AB"  then preg_win=Algorithm_BDOB-168;
run;

/* assgin GA to those records with criteria2 according to ICD codes */
proc sql undopolicy=none nowarn;
	create table criteria2_1 as 
	select 
		a.ID, a.Algorithm_OUT, a.Algorithm_BDOB, a.Algorithm_START, a.Algorithm_GA, a.preg_win,
		b.DAY as DAY_old, b.event_time, criteria2,
		case when a.preg_win <= b.event_time <= a.Algorithm_BDOB then 1 else 0 end  as BTW /*check if the dianosis falls in the pregnancy*/
	from criteria2 as a 
	left join in.criteria2 as b 
	on a.ID = b.ID
	order by a.ID, a.Algorithm_BDOB, BTW desc, event_time desc;
quit; 
/*data test;
	set criteria2_1;
	if event_time ne .;
run;
*/
proc sort data=criteria2_1 out=criteria2_10 nodupkey;
	by ID algorithm_bdob algorithm_out;
run; 

data in.assignday ;
	set criteria2_10;
	format DAY 3. FINAL_BDOB yymmdd10. FINAL_START yymmdd10.;  
	DAY=.;
	if Algorithm_OUT = "LB" then do;
		if BTW=1  then DAY = DAY_old;
		else DAY =273;
	end;
	else if Algorithm_OUT = "SB" then DAY =196;
	else if Algorithm_OUT = "SA" or Algorithm_OUT = "AB" then DAY =70;
	else if Algorithm_OUT = "TRO" or Algorithm_OUT = "ECT" then DAY =56;
	else if Algorithm_OUT = "DELIV" then DAY=273;

	FINAL_OUT = Algorithm_OUT;
	FINAL_BDOB = Algorithm_BDOB; 
	FINAL_START = Algorithm_BDOB-DAY+1;
	FINAL_GA = intck("week",FINAL_START, FINAL_BDOB);
run;
/* assign final gestational week */
data in.final_total;
	set other in.assignday;

	if criteria1=1 or criteria5=1 then do;
		FINAL_OUT = Algorithm_OUT;
		FINAL_BDOB = Algorithm_BDOB;
		FINAL_START = Algorithm_START;
		FINAL_GA = Algorithm_GA;
	end;

	else if criteria3=1 then do;
		FINAL_OUT = BIRTH_OUT;
		FINAL_BDOB = BIRTH_BDOB;
		FINAL_START = BIRTH_START;
		FINAL_GA = BIRTH_GA;
	end;

	if criteria5=1 and FINAL_GA=. then do;
		if Algorithm_OUT = "LB" then DAY=273;
		else if Algorithm_OUT = "SB" then DAY =196;
		else if Algorithm_OUT = "SA" or "AB" then DAY =70;
		else if Algorithm_OUT = "TRO" or "ECT" then DAY =56;
		else if Algorithm_OUT = "DELIV" then DAY=273;
		
		FINAL_START = Algorithm_BDOB-DAY+1; 
		FINAL_GA = intck("week",FINAL_START, FINAL_BDOB);
	end;
run; 

data in.final_total;
	set in.final_total;
	keep ID 
			Algorithm_OUT Algorithm_BDOB Algorithm_START Algorithm_GA
			BIRTH_OUT BIRTH_BDOB BIRTH_START BIRTH_GA DEL_NO DELORDER  SEX WEIGHT BIRTH_YM_M
			FINAL_OUT  FINAL_BDOB FINAL_START FINAL_GA
			ORDER O_O BDOB_Diff
			criteria1 criteria2 criteria3 criteria4 criteria5;
run;

/* delete duplicate criteria3 (those DELIV_LB)  and duplicate criteria5*/
data criteria3 criteria5 other2;
	set in.final_total;
	if criteria3=1 then output criteria3;
	else if criteria5=1 then output criteria5;
	else output other2;
run;
proc sort data= criteria3 nodupkey; 
	by ID BIRTH_OUT  BIRTH_BDOB BIRTH_START BIRTH_GA DEL_NO DELORDER;
run; 
proc sort data= criteria5 nodupkey; by ID FINAL_OUT  FINAL_BDOB FINAL_START FINAL_GA; 
run; 


data in.final_total;
	set criteria3 criteria5 other2;
	run; 
data in.final;
	set in.final_total;
	if criteria4 =1 then delete;
	if criteria3 ne 1 then do; del_no=""; delorder="";end; 
run; 
%mend;
data;run;
