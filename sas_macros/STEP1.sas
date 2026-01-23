/******************************************************************************************************
													 Step 1 RETRIEVE AND DEFINE OUTCOMES

	Extract records from source data (diagnosis code and BRD), including pregnancy outcomes and data needed for GA calculation.
	Here we only restrict to women 

	Pregnancy outcomes: in.LB in.ECT in.AB in.SA in.TRO in.SB in.DELIV 
	GA calculation: in.first_trim in.second_trim in.third_trim in.preterm in.antenatal in.criteria2
******************************************************************************************************/ 

%macro INPATIENT(begin, end);/*inpatient*/
	%do year=&begin %to &end;
		%do month=1 %to 12;
			%let m1=%sysfunc(cat(000, &month));
			%let mm=%substr(&m1, %length(&m1)-1, 2); 
				data aa;
					set  data.H_nhi_ipdto&year.&mm;
					if strip(ORDER_CODE) in &ORDER_GA. then do;
						    outcome_v = 1;
						    outcome_antenatal = ORDER_CODE;
					end;

					if outcome_v=1;
					keep ORDER_CODE  outcome_v outcome_antenatal FEE_YM APPL_TYPE APPL_DATE CASE_TYPE SEQ_NO HOSP_ID EXE_BEG_DATE;
				run;

				proc sql undopolicy=none nowarn;
					create table abcde as
					select  a.id, 
					b.in_date, b.ICD9CM_1, b.ICD9CM_2, b.ICD9CM_3, b.ICD9CM_4, b.ICD9CM_5, b.ICD_OP_CODE1, b.ICD_OP_CODE2, b.ICD_OP_CODE3, 
					%if &year >= 100 %then c.EXE_BEG_DATE,;
					%if &year < 100 %then c.APPL_DATE,;
					c.outcome_v, c.outcome_antenatal
					from in.women as a
					left join data.H_nhi_ipdte&year. as b
					on a.id = b.id
					left join aa as c
					on c.FEE_YM=b.FEE_YM and c.APPL_TYPE=b.APPL_TYPE and c.APPL_DATE=b.APPL_DATE and c.CASE_TYPE=b.CASE_TYPE and c.SEQ_NO=b.SEQ_NO and c.HOSP_ID=b.HOSP_ID;
				quit;

		data outcome.in_outcome&year.&mm.;
			set abcde;
				format DX_CODE PCS_CODE $10.;
				if &year ge 100 then do;
					drug_begin=mdy(substr(EXE_BEG_DATE, 6, 2), substr(EXE_BEG_DATE, 9, 2), substr(EXE_BEG_DATE, 1, 4));
				end;
				else do;
					drug_begin=mdy(substr(APPL_BEG_DATE, 5, 2), substr(APPL_BEG_DATE, 7, 2), substr(APPL_BEG_DATE, 1, 4));
				end;
				year=year(drug_begin);
				in_date_c=left(put(in_date, $8.)); 
				in_date_y=mdy(substr(in_date_c, 5, 2), substr(in_date_c, 7, 2), substr(in_date_c, 1, 4));
				APPL_BEG_DATE_y=input(APPL_BEG_DATE, yymmdd10.);
				if APPL_BEG_DATE_y ne . then event_time=APPL_BEG_DATE_y;
				else event_time=in_date_y;
				/*if year < &bb+1911 then delete;*/

					array icd_d{*} ICD9CM_:;
					do i=1 to dim(icd_d);
						START= substr(icd_d[i],1,1); 
						if START in ("P", "V","6","O","Z") then do;

/* neonatal outcomes */
							if icd_d[i] in: &ICD_LB. then do; outcome_LB = 1; DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_ECT.  then do; outcome_ECT = 1; DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_AB. then do; outcome_AB = 1; DX_CODE=icd_d[i]; end; 
							if icd_d[i] in: &ICD_SA.  then do; outcome_SA = 1;  DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_TRO.   then do; outcome_TRO  = 1; DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_SB.   then do; outcome_SB = 1;  DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_DELIV.  then do; outcome_DELIV = 1; DX_CODE=icd_d[i]; end;
/* further assign gestation weeks */
							if icd_d[i] in: &ICD_TERM.  then outcome_term = 1;
							if icd_d[i] in: &ICD_1st_TRIMESTER. then outcome_first_trim = 1;
							if icd_d[i] in: &ICD_2nd_TRIMESTER. then outcome_second_trim = 1;
							if icd_d[i] in: &ICD_3rd_TRIMESTER. then outcome_third_trim = 1;
							if icd_d[i] in: &ICD_PRETERM.  then outcome_preterm = 1;

/* further assign gestation weeks */
							if icd_d[i] in: ("P0721") then do; outcome_criteria2 = 1; DAY = 154; end;
							else if icd_d[i] in: ("P0722") then do; outcome_criteria2 = 1; DAY = 161; end;
							else if icd_d[i] in: ("P0723") then do; outcome_criteria2 = 1; DAY = 168; end;
							else if icd_d[i] in: ("P0724") then do; outcome_criteria2 = 1; DAY = 175; end;
							else if icd_d[i] in: ("P0725") then do; outcome_criteria2 = 1; DAY = 182; end;
							else if icd_d[i] in: ("P0726") then do; outcome_criteria2 = 1; DAY = 189; end;
							else if icd_d[i] in: ("P0731") then do; outcome_criteria2 = 1; DAY = 196; end;
							else if icd_d[i] in: ("P0732") then do; outcome_criteria2 = 1; DAY = 203; end;
							else if icd_d[i] in: ("P0733") then do; outcome_criteria2 = 1; DAY = 210; end;
							else if icd_d[i] in: ("P0734") then do; outcome_criteria2 = 1; DAY = 217; end;
							else if icd_d[i] in: ("P0735") then do; outcome_criteria2 = 1; DAY = 224; end;
							else if icd_d[i] in: ("P0736") then do; outcome_criteria2 = 1; DAY = 231; end;
							else if icd_d[i] in: ("P0737") then do; outcome_criteria2 = 1; DAY = 238; end;
							else if icd_d[i] in: ("P0738") then do; outcome_criteria2 = 1; DAY = 245; end;
							else if icd_d[i] in: ("P0739") then do; outcome_criteria2 = 1; DAY = 252; end;
							else if icd_d[i] in: ("O6012") then do; outcome_criteria2 = 1; DAY = 182; end;
							else if icd_d[i] in: ("O6013") then do; outcome_criteria2 = 1; DAY = 238; end;
							else if icd_d[i] in: ("O6014") then do; outcome_criteria2 = 1; DAY = 245; end;
							else if icd_d[i] in: ("V272", "V3100", "V3101", "V3200", "V3201", "V3300", "V3301", "V311", "V312", "V321", "V322", "V331", "V332", "65100", "65101", "65103", "65130", "65131", "65133", "Z372", "Z383", "Z384", "Z385", "O300") then do; outcome_criteria2 = 1; DAY = 252; end;
							else if icd_d[i] in: ("V3400", "V3500", "V3600", "V3700", "V3401", "V3501", "V3601", "V3701", "V275", "V276", "V341", "V342", "V351", "V352", "V361", "V362", "V371", "V372", "65180", "65181", "65183", "65190", "65191", "65193", "65370", "65371", "65373", "64600", "64601", "64603", "65160", "65161", "65163", "65140", "65141", "65143", "65110", "65111", "65113", "Z3751", "Z3861", "Z3862", "O31", "Z3750", "Z3753", "Z3754", "Z3759", "Z3865", "Z3866", "Z3868", "Z3869") then do; outcome_criteria2 = 1; DAY = 231; end;
							else if icd_d[i] in: ("65120", "65121", "65123", "Z3752", "Z3863", "Z3864", "O302") then do; outcome_criteria2 = 1; DAY = 217; end;

						end;
					end;

					array icd_op{*} ICD_OP_CODE:;
					do j=1 to dim(icd_op);
/* neonatal outcomes */
						if icd_op[j] in: &PROC_ECT. then do; PCS_CODE=icd_op[j]; outcome_ECT = 1; end;
						if icd_op[j] in: &PROC_AB.  then do; PCS_CODE=icd_op[j];  outcome_AB = 1;end;
						if icd_op[j] in: &PROC_DELIV.   then do; PCS_CODE=icd_op[j]; outcome_DELIV = 1;end;
					end;


/* further assign gestation weeks */
						/*if strip(ORDER_CODE) in &ORDER_GA. then do;
						    outcome_v = 1;
						    outcome_antenatal = ORDER_CODE;
						end;*/

					if sum(of outcome: )>0 then output outcome.in_outcome&year.&mm.;
		run;

			data  outcome.in_outcome&year.&mm.;
				set  outcome.in_outcome&year.&mm.;
				keep id event_time outcome: DAY DX_CODE PCS_CODE;
			run;	

			proc sort data=outcome.in_outcome&year.&mm nodup;
				by id;
			run;

		%end;
		data outcome.in_outcome&year.;
			set outcome.in_outcome&year.01-outcome.in_outcome&year.12;
		run;
		proc sort data=outcome.in_outcome&year. nodup;
			by id;
		run;
	%end;
%mend;

%macro OUTPATIENT(begin, end); /*outpatient*/
	%do year=&begin %to &end;
		%do month=1 %to 12;
			%let m1=%sysfunc(cat(000, &month));
			%let mm=%substr(&m1, %length(&m1)-1, 2);
				data aa;;
					set data.H_nhi_opdto&year.&mm._10;
					if strip(DRUG_NO) in &ORDER_GA. then do;
						    outcome_v = 1;
						    outcome_antenatal = DRUG_NO;
					end;
					if outcome_v=1;
					keep DRUG_NO outcome_v outcome_antenatal FEE_YM APPL_TYPE APPL_DATE CASE_TYPE SEQ_NO HOSP_ID;
				run;

				proc sql undopolicy=none nowarn;
					create table abcde as
					select a.id, b.func_date, b.TREAT_END_DATE, b.ICD9CM_1, b.ICD9CM_2, b.ICD9CM_3, b.ICD_OP_CODE1, c.outcome_v, c.outcome_antenatal
					from in.women as a
					left join data.H_nhi_opdte&year.&mm._10 as b
					on a.id = b.id
					left join  aa as c
					on c.FEE_YM=b.FEE_YM and c.APPL_TYPE=b.APPL_TYPE and c.APPL_DATE=b.APPL_DATE and c.CASE_TYPE=b.CASE_TYPE and c.SEQ_NO=b.SEQ_NO and c.HOSP_ID=b.HOSP_ID;
				quit;

		data outcome.out_outcome&year.&mm;
			set abcde;
				format DX_CODE PCS_CODE$10.;
				DRUG_NO_c=left(put(DRUG_NO, $15.));
				func_date_c=left(put(func_date, $8.)); 
				func_date_y=mdy(substr(func_date_c, 5, 2), substr(func_date_c, 7, 2), substr(func_date_c, 1, 4));
				TREAT_END_DATE_c=left(put(TREAT_END_DATE, $8.));
				TREAT_END_DATE_y=mdy(substr(TREAT_END_DATE_c, 5, 2), substr(TREAT_END_DATE_c, 7, 2), substr(TREAT_END_DATE_c, 1, 4));

				if TREAT_END_DATE_y ne . then drug_begin=TREAT_END_DATE_y;
				else drug_begin=func_date_y;
				year=year(drug_begin);
				event_time = drug_begin;
				if year <&bb+1911 then delete;

					array icd_d{*} ICD9CM_:;
					do i=1 to dim(icd_d);

						START= substr(icd_d[i],1,1); 
						if START in ("P", "V","6","O","Z") then do;

/* neonatal outcomes */
							if icd_d[i] in: &ICD_LB. then do; outcome_LB = 1; DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_ECT.  then do; outcome_ECT = 1; DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_AB. then do; outcome_AB = 1; DX_CODE=icd_d[i]; end; 
							if icd_d[i] in: &ICD_SA.  then do; outcome_SA = 1;  DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_TRO.   then do; outcome_TRO  = 1; DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_SB.   then do; outcome_SB = 1;  DX_CODE=icd_d[i]; end;
							if icd_d[i] in: &ICD_DELIV.  then do; outcome_DELIV = 1; DX_CODE=icd_d[i]; end;
/* further assign gestation weeks */
							if icd_d[i] in: &ICD_TERM.  then outcome_term = 1;
							if icd_d[i] in: &ICD_1st_TRIMESTER. then outcome_first_trim = 1;
							if icd_d[i] in: &ICD_2nd_TRIMESTER. then outcome_second_trim = 1;
							if icd_d[i] in: &ICD_3rd_TRIMESTER. then outcome_third_trim = 1;
							if icd_d[i] in: &ICD_PRETERM.  then outcome_preterm = 1;

/* further assign gestation weeks */
							if icd_d[i] in: ("P0721") then do; outcome_criteria2 = 1; DAY = 154; DX_CODE=icd_d[i]; end;
							else if icd_d[i] in: ("P0722") then do; outcome_criteria2 = 1; DAY = 161; DX_CODE=icd_d[i]; end;
							else if icd_d[i] in: ("P0723") then do; outcome_criteria2 = 1; DAY = 168;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0724") then do; outcome_criteria2 = 1; DAY = 175;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0725") then do; outcome_criteria2 = 1; DAY = 182;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0726") then do; outcome_criteria2 = 1; DAY = 189;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0731") then do; outcome_criteria2 = 1; DAY = 196; DX_CODE=icd_d[i]; end;
							else if icd_d[i] in: ("P0732") then do; outcome_criteria2 = 1; DAY = 203;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0733") then do; outcome_criteria2 = 1; DAY = 210;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0734") then do; outcome_criteria2 = 1; DAY = 217;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0735") then do; outcome_criteria2 = 1; DAY = 224;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0736") then do; outcome_criteria2 = 1; DAY = 231;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0737") then do; outcome_criteria2 = 1; DAY = 238;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0738") then do; outcome_criteria2 = 1; DAY = 245;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("P0739") then do; outcome_criteria2 = 1; DAY = 252;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("O6012") then do; outcome_criteria2 = 1; DAY = 182;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("O6013") then do; outcome_criteria2 = 1; DAY = 238;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("O6014") then do; outcome_criteria2 = 1; DAY = 245;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("V272", "V3100", "V3101", "V3200", "V3201", "V3300", "V3301", "V311", "V312", "V321", "V322", "V331", "V332", "65100", "65101", "65103", "65130", "65131", "65133", "Z372", "Z383", "Z384", "Z385", "O300") then do; outcome_criteria2 = 1; DAY = 252; DX_CODE=icd_d[i]; end;
							else if icd_d[i] in: ("V3400", "V3500", "V3600", "V3700", "V3401", "V3501", "V3601", "V3701", "V275", "V276", "V341", "V342", "V351", "V352", "V361", "V362", "V371", "V372", "65180", "65181", "65183", "65190", "65191", "65193", "65370", "65371", "65373", "64600", "64601", "64603", "65160", "65161", "65163", "65140", "65141", "65143", "65110", "65111", "65113", "Z3751", "Z3861", "Z3862", "O31", "Z3750", "Z3753", "Z3754", "Z3759", "Z3865", "Z3866", "Z3868", "Z3869") then do; outcome_criteria2 = 1; DAY = 231;  DX_CODE=icd_d[i];end;
							else if icd_d[i] in: ("65120", "65121", "65123", "Z3752", "Z3863", "Z3864", "O302") then do; outcome_criteria2 = 1; DAY = 217;  DX_CODE=icd_d[i];end;
						end;
					end;

					array icd_op{*} ICD_OP_CODE:;
					do j=1 to dim(icd_op);
/* neonatal outcomes */
						if icd_op[j] in: &PROC_ECT. then do; PCS_CODE=icd_op[j]; outcome_ECT = 1; end;
						if icd_op[j] in: &PROC_AB.  then do; PCS_CODE=icd_op[j]; outcome_AB = 1;end;
						if icd_op[j] in: &PROC_DELIV.   then do; PCS_CODE=icd_op[j]; outcome_DELIV = 1;end;
					end;

/* further assign gestation weeks */
/*						if strip(DRUG_NO) in &ORDER_GA. then do;
						    outcome_v = 1;
						    outcome_antenatal = DRUG_NO;
						end;*/

					if sum(of outcome: )>0 then output outcome.out_outcome&year.&mm;
		run;

			data  outcome.out_outcome&year.&mm;
				set  outcome.out_outcome&year.&mm;
				keep id event_time  outcome: DAY DX_CODE PCS_CODE;
			run;	

			proc sort data=outcome.out_outcome&year.&mm nodup;
				by id;
			run;
		%end;
		data outcome.out_outcome&year.;
			set outcome.out_outcome&year.01-outcome.out_outcome&year.12;
		run;
		proc sort data=outcome.out_outcome&year. nodup;
			by id;
		run;
	%end;
%mend;



%macro BIRTH (begin, end); /*BRD: we redefine SB with < 20 wk GA as SA*/
%do yr=&begin. %to &end.;
	data birth_&yr.;
		set data.H_bhp_birth&yr.;
		
		format ID  BIRTH_OUT $12.;
		
		ID=ID_M;

		if L_D = 2 then do;
			if WEEK GE 20 then BIRTH_OUT="SB";
			else BIRTH_OUT = "SA";
		end;
		else do;
			BIRTH_OUT="LB";
		end;

		DOB= input(BIRTHDAY, yymmdd10.);
		format DOB yymmdd10.;

		keep ID L_D BIRTH_OUT DOB WEEK DEL_NO DELORDER SEX WEIGHT BIRTH_YM_M;
	run;
%end;
	data in.birth;
		set birth_&bb.-birth_&ee.;
	run;
	proc sort data=in.birth nodup; by id; run;

	proc sql; /*re-calculate DOB for multiple pregnancy : we take latter BDOB -GA*7 as mutual LMP, adding back GA*7 as event date for other fetus*/
		create table birth as 
		select *, max( input(del_no, 1.)) as fetus, max(WEEK) as maxGA, max(DOB) as END format=yymmdd10., 
					max(DOB)-max(week)*7  as LMP format=yymmdd10., 
					(max(DOB)-max(week)*7)+WEEK*7 as BDOB format=yymmdd10.
		from in.birth
		group by ID, DOB
		having ID ne "";
	quit;

	data birth;
		retain ID BIRTH_OUT LMP END BDOB;
		set birth;
		drop fetus maxGA DOB;
	run;
	data in.birth;
		retain ID BIRTH_OUT LMP END DOB;
		format DOB yymmdd10.;
		set birth;
		DOB =BDOB;
		drop BDOB;
	run;
%mend;
	
/* assign ICD-10 for preterm, first/second/third trimester, term into corresponded gestational weeks */
%macro CLEAN(var);

	%let keep_vars = id event_time outcome;

    data _null_;
        length keep_vars $200;
        keep_vars = "&keep_vars";

        if "&var" = "criteria2" then keep_vars = catx(' ', keep_vars, 'DAY');
        else if "&var" = "term" or "&var" = "first_trim" or "&var" = "second_trim" 
                 or "&var" = "third_trim" or "&var" = "preterm" then 
            keep_vars = catx(' ', keep_vars, 'Preg_start');
        else if "&var" = "antenatal" then keep_vars = catx(' ', keep_vars, 'outcome_antenatal');

        call symputx('keep_vars', keep_vars);
    run;

data in.&var.;
	set in.&var.;
	outcome="&var.";

	/* Calculate Preg_start based on &var. value */
	%if &var. = term %then %do;
		Preg_start = event_time - 273 + 1;
	%end;
	%else %if &var. = first_trim %then %do;
		Preg_start = event_time - 70 + 1;
	%end;
	%else %if &var. = second_trim %then %do;
		Preg_start = event_time - 147 + 1;
	%end;
	%else %if &var. = third_trim %then %do;
		Preg_start = event_time - 241 + 1;
	%end;
	%else %if &var. = preterm %then %do;
		Preg_start = event_time - 245 + 1;
	%end;

	/* Keep relevant variables */
	keep &keep_vars.;
run;

proc sort data=in.&var. nodup; by id event_time outcome; run;

%mend;

%macro ANTENATAL_VISIT;

data in.antenatal;/* assign antenatal visit into corresponded gestational weeks */
	/* ICD-10 with detailed GA and order_code was inconsistent.
	we identify those coding with specific order_code and their corresponded ICD-10 
	then adjusted the GA according to the mean value of corresponded ICD-10. The original definitions of Order Codes are in NOTE.  */
	set in.antenatal;

	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('6A', '6E') then do; ult = 1; ORDER_WK =10; end;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('60', '6A') then do; ult = 1; ORDER_WK =10; end; 

	if event_time GE input('20010601', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('61', '62') then do; scan = 1; ORDER_WK =20; end;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('61', '62') then do; scan = 1; ORDER_WK =20; end;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('61', '6B') then do; scan = 1; ORDER_WK =20; end;

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('41', '51') then ORDER_WK =10;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('4A', '5A') then ORDER_WK =8;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('40', '5A') then ORDER_WK =8; /*Original defined GA week by order code =8*/

	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('41', '51') then ORDER_WK =10;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('41', '5B') then ORDER_WK =10;

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('42', '52') then ORDER_WK =15;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('42', '52') then ORDER_WK =16;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('42', '5C') then ORDER_WK =16; /*Original defined GA week by order code =16*/

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('43', '53') then ORDER_WK =20;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('43', '53') then ORDER_WK =20;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('43', '5D') then ORDER_WK =20; 

	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('4B', '5B') then ORDER_WK =24;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('44', '5E') then ORDER_WK =24;

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('44', '54') then ORDER_WK =24;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('44', '54') then ORDER_WK =28;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('45', '5F') then ORDER_WK =28; /*Original defined GA week by order code =28*/

	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('4C', '5C') then ORDER_WK =30;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('46', '5G') then ORDER_WK =30;

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('45', '55') then ORDER_WK =25;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('45', '55') then ORDER_WK =32;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('47', '5H') then ORDER_WK =32; /*Original defined GA week by order code =32*/

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('46', '56') then ORDER_WK =30;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('46', '56') then ORDER_WK =33;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('48', '5I') then ORDER_WK =34; /*Original defined GA week by order code =34*/

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('47', '57') then ORDER_WK =34;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('47', '57') then ORDER_WK =35;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('49', '5J') then ORDER_WK =36; /*Original defined GA week by order code =36*/

	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('4D', '5D') then ORDER_WK =36;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('50', '5K') then ORDER_WK =37; /*Original defined GA week by order code =37*/

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('48', '58') then ORDER_WK =35;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('48', '58') then ORDER_WK =37;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('51', '5L') then ORDER_WK =38; /*Original defined GA week by order code =38*/

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('49', '59') then ORDER_WK =36;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('49', '59') then ORDER_WK =38;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('52', '5M') then ORDER_WK =38; /*Original defined GA week by order code =39*/

	if event_time GE input('19950301', yymmdd10.) and event_time LE input('20210630', yymmdd10.) and outcome_antenatal in  ('50', '60') then ORDER_WK =37;
	if event_time GE input('20210701', yymmdd10.) and event_time LE input('20211231', yymmdd10.) and outcome_antenatal in  ('50', '60') then ORDER_WK =38;
	if event_time GE input('20220101', yymmdd10.) and outcome_antenatal in  ('53', '5N') then ORDER_WK =39;/*Original defined GA week by order code =40*/

	Preg_start = event_time - ORDER_WK*7 +1 ;
run;
%mend;
