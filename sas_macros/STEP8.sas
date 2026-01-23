/*algorithm_step*algorithm_out*/
%macro Tabulate_ALG_GA;
proc freq data=  in.preg_start;
    tables step*outcome / out=freq_table noprint;
run;

data freq_table;
    set freq_table;
    if missing(step) then step = 99;
run;

proc sql;
    create table freq_table_with_pct as
    select *,count/sum(count)*100 as pct
    from freq_table
	group by outcome;
quit;
  /* 2. 用 PROC SQL pivot 成寬表，只留各 outcome 的 count */
  proc sql;
    create table cnt as
    select step,
      sum(case when outcome='LB'    then count else 0 end) as LB,
      sum(case when outcome='SB'    then count else 0 end) as SB,
      sum(case when outcome='DELIV' then count else 0 end) as DELIV,
      sum(case when outcome='TRO'   then count else 0 end) as TRO,
      sum(case when outcome='ECT'   then count else 0 end) as ECT,
      sum(case when outcome='SA'    then count else 0 end) as SA,
      sum(case when outcome='AB'    then count else 0 end) as AB
    from freq_table
    group by step;
  quit;
  /* 3. 建立 step → seq + label 的映射表 */
  data labels;
    length code 3.  seq label $200.;
    input code 3. seq label & $200.;
    datalines4;
1   1    1. First ultrasound start date = service_date - GA*7 + 1 (GA=10)
2   2    2. Anatomic scan start date  = service_date - GA*7 + 1 (GA=20)
3   3    3. Full term codes for LB & SB  start date = code_date - 273 + 1
4   4    4. Prenatal service start date  = service_date - GA*7 + 1
5	 5		5.Trimester codes	
5   5.1  ‧ First trimester codes  start date = code_date - 70  + 1
6   5.2  ‧ Second trimester codes start date = code_date - 147 + 1
7   5.3  ‧ Third trimester codes  start date = code_date - 241 + 1
8   6    6. Preterm birth codes  start date = code_date - 245 + 1
99  7	7. GA unavailable 
;;;;
  run;

 proc sql;
    create table table_ALG_GA as
    select a.label as STEP,
           coalesce(b.LB,   0) as LB   format=comma12.,
           coalesce(b.SB,   0) as SB   format=comma12.,
           coalesce(b.DELIV,0) as DELIV format=comma12.,
           coalesce(b.TRO,  0) as TRO  format=comma12.,
           coalesce(b.ECT,  0) as ECT  format=comma12.,
           coalesce(b.SA,   0) as SA   format=comma12.,
           coalesce(b.AB,   0) as AB   format=comma12.
    from labels as a
    left join cnt    as b
      on a.code = b.step
    order by a.seq;
  quit;

  ods escapechar='^';
  options nodate nonumber;
  proc report data=table_ALG_GA nowd headline headskip;
    column STEP LB SB DELIV TRO ECT SA AB;
    define STEP  / display 'STEP'   style(header)={just=left} width=80 flow;
    define LB     / display 'LB';
    define SB     / display 'SB';
    define DELIV  / display 'DELIV';
    define TRO    / display 'TRO';
    define ECT    / display 'ECT';
    define SA     / display 'SA';
    define AB     / display 'AB';
  run;
%mend;
/*algorithm_OUT*criteria 次數分配表*/
%macro Tabulate_ALGxBirth;
data data_set_2;
	set  in.final_total;
	array cri criteria:;
		do over cri;
			if cri =1 then criteria =label(cri); format criteria $10.;
		end;
run;
proc freq data=  data_set_2;
    tables Algorithm_OUT*criteria / out=freq_table_2 ;
run;

proc sql;
    create table freq_table_with_pct_2 as
    select Algorithm_OUT,
           sum(case when criteria="criteria1" then count else 0 end) as criteria1_n,
           sum(case when criteria="criteria1" then count else 0 end) * 100 / sum(count) as criteria1_pct,
           sum(case when criteria="criteria2"  then count else 0 end) as criteria2_n,
           sum(case when criteria="criteria2"  then count else 0 end) * 100 / sum(count) as criteria2_pct,
           sum(case when criteria="criteria3"  then count else 0 end) as criteria3_n,
           sum(case when criteria="criteria3"  then count else 0 end) * 100 / sum(count) as criteria3_pct,
           sum(case when criteria="criteria4"  then count else 0 end) as criteria4_n,
           sum(case when criteria="criteria4"  then count else 0 end) * 100 / sum(count) as criteria4_pct,
           sum(case when criteria="criteria5"  then count else 0 end) as criteria5_n,
           sum(case when criteria="criteria5"  then count else 0 end) * 100 / sum(count) as criteria5_pct
    from freq_table_2 
    group by Algorithm_OUT;
quit;


data freq_table_with_pct_2;
  set freq_table_with_pct_2;
  length rank 8;
  select(Algorithm_OUT);
    when('LB')    rank=1;
    when('SB')    rank=2;
    when('DELIV') rank=3;
    when('TRO')   rank=4;
    when('ECT')   rank=5;
    when('SA')    rank=6;
    when('AB')    rank=7;
    otherwise     rank=99;  /* 萬一有新類別就放最後 */
  end;
run;

proc sort data=freq_table_with_pct_2; 
  by rank; 
run;
%mend;
/*after step6*/
%macro Tabulate_ValidGA;
proc freq data=in.validGA noprint;
  tables outcome / out=freq_validGA outpct;
run;
proc sql;
  create table Valid_GA as
  select
    outcome as OUTCOME,
    count, percent
  from freq_validGA
  where not missing(outcome)
  order by
    case outcome
      when 'LB'    then 1
      when 'SB'    then 2
      when 'DELIV' then 3
      when 'TRO'   then 4
      when 'ECT'   then 5
      when 'SA'    then 6
      when 'AB'    then 7
      else 99
    end;
quit;
%mend;
%macro Tabulate_Flow;

proc sql;
	create table flow_1 as
	select "Total Fetus Number after Join BRD" as Label format=$50. length=50, count(ID) as N
	from in.final;
quit;
proc sql;
	create table Flow_2 as
	select "Total Fetus Number with valid GA" as Label format=$50., count(ID) as N
	from in.validGA;
quit;
proc sql;
	create table Flow_3 as
	select "Total Fetus Number with Valid Interval" as Label format=$50., count(ID) as N
	from out.pregnancy_cohort;
quit;

data flow;
	set flow_1 flow_2 flow_3;
run;
%mend;


%macro Tabulate_Final;
proc sql;
  create table mother_pregcount as
  select ID, count(distinct PREG_NO) as num_pregnancies
  from out.pregnancy_cohort
  group by ID;
quit;
proc freq data=mother_pregcount noprint;
  tables num_pregnancies / out=pregnancy_groups_raw;
run;
proc sql;
  create table pregnancy_summary as
  select 
    count(distinct ID || put(PREG_NO, z3.)) as total_pregnancies,
    sum(FETUS = 1) as single_preg,
    sum(FETUS > 1) as multiple_preg,
    sum(FETUS = 2) as twin,
    sum(FETUS = 3) as triplet,
    sum(FETUS > 3) as other
  from out.pregnancy_cohort;
quit;
proc freq data=out.pregnancy_cohort noprint;
  tables OUTCOME / out=fetal_outcomes_raw;
run;

/*  Ever-pregnant women */
proc sql noprint;
  select sum(count) into :total_count from pregnancy_groups_raw;
quit;

data pregnant_women_table;
  length category $100;
  format percent 6.1;
  category = "EVER-PREGNANT WOMEN BY NUMBER OF PREGNANCIES"; n = .; percent = .; output;
  category = "Total"; n = &total_count; percent = .; output;
  do i = 1 to nobs;
    set pregnancy_groups_raw nobs=nobs point=i;
    select (num_pregnancies);
      when (1) category = " with 1 pregnancies";
      when (2) category = " with 2 pregnancies";
      when (3) category = " with 3 pregnancies";
      otherwise category = " with >=4 pregnancies";
    end;
    n = count;
    percent = 100 * count / &total_count;
    output;
  end;
  stop;
  keep category n ;
run;

/* Pregnancies */
data pregnancy_table;
  length category $100;
  set pregnancy_summary;
  if _N_ = 1 then do;
    category = "TOTAL PREGNANCIES";
    n = .;
    percent = .;
    output;
  end;
  category = "Total";             n = total_pregnancies; percent = .; output;
  category = "Single pregnancy";  n = single_preg;        percent = .; output;
  category = "Multiple pregnancy";n = multiple_preg;      percent = .; output;
  category = "– Twin";            n = twin;               percent = .; output;
  category = "– Triplet";         n = triplet;            percent = .; output;
  category = "– Other";           n = other;              percent = .; output;
  keep category n ;
run;

/* Fetal outcomes */
data fetal_outcomes_table;
  length category $100;
  array types[7] $ _temporary_ ("LB","SB","TRO","ECT","SA","AB","DELIV");
  array labels[7] $100 _temporary_ (
    " Live birth (LB)",
    " Stillbirth (SB)",
    " Gestational Trophoblastic Disease (TRO)",
    " Ectopic (ECT)",
    " Spontaneous abortion (SA)",
    " Induced abortion (AB)",
    " Other delivery (DELIV)"
  );

  category = "TOTAL FETUSES"; n = .; percent = .; output;

  if 0 then set fetal_outcomes_raw;  
  declare hash h(dataset:"fetal_outcomes_raw");
  h.defineKey("OUTCOME"); h.defineData("count"); h.defineDone();

  total_fetus = 0;
  do i = 1 to dim(types);
    outcome = types[i];
    rc = h.find();
    count = ifn(rc=0, count, 0);
    total_fetus + count;
  end;
  category = "Total"; n = total_fetus; percent = .; output;

  do i = 1 to dim(types);
    outcome = types[i];
    category = labels[i];
    rc = h.find();
    count = ifn(rc=0, count, 0);
    n = count; percent = .; output;
  end;

  keep category n ;
run;
data combined_summary;
	set pregnant_women_table  pregnancy_table  fetal_outcomes_table;
run; 
%mend;

%macro OUTPUT_EXCEL;
%let start_yr = %eval(&bb + 1911);   /* 2016 */
%let end_yr = %eval(&ee + 1911);     /* 2022 */
%let today = %sysfunc(today(), yymmddn8.);  /* 20250617 */
%let filename = Pregnancy_&start_yr.to&end_yr._&today..xlsx;

proc template;
  define style styles.StatNoFill;
    parent = styles.statistical;
	style SystemTitle / background=_undef_;
	class body / background=_undef_ ;
	class Data / background=_undef_;
    class Header / background=_undef_;
  end;
run;

ods excel file="&ROUTE.\&filename"
    style=StatNoFill
    options(
      /*sheet_name      = "Cohort info"*/
      embedded_titles = "yes"
      frozen_headers  = "yes"
      autofilter      = "none"
      zoom            = "100"
    );
/* ────────────────  Algorithm_GA_step ────────────────*/
  title  "Algorithm GA Assign Step";
  title2 "Data period: &start_yr to &end_yr | Generated on: &today";

  ods excel options(sheet_name="Algorithm_GA_step" ); 
  proc report data=table_ALG_GA nowd headline headskip;
    column STEP LB SB DELIV TRO ECT SA AB;
    define STEP  / display 'STEP'    style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={background=cxA9CBD1
                                 foreground=black
                                 font_weight=bold} ;
    define LB     / display 'LB'         style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={just=right};
    define SB     / display 'SB' style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={just=right};
    define DELIV  / display 'DELIV' style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={just=right};
    define TRO    / display 'TRO' style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={just=right};
    define ECT    / display 'ECT' style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={just=right};
    define SA     / display 'SA' style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={just=right};
    define AB     / display 'AB' style(header)={background=cx3F6E76 foreground=white font_weight=bold}        style(column)={just=right};

run;
  /* ────────────────  ALGxBirth ──────────────── */
  ods excel options(sheet_name="ALGxBirth");

  title  "Algorithm-identified Outcomes Join BRD";
  title2  "Data period: &start_yr to &end_yr | Generated on: &today";

proc report data=freq_table_with_pct_2 nowd headline headskip;
  column Algorithm_OUT
         criteria1_n criteria1_pct
         criteria2_n criteria2_pct
         criteria3_n criteria3_pct
         criteria4_n criteria4_pct
         criteria5_n criteria5_pct;

  define _ALL_ / style(header)={
                           background=cx3F6E76
                           foreground=white
                           font_weight=bold
                       };
  define Algorithm_OUT / display ' '
                         style(header)={
                           background=cx3F6E76
                           foreground=white
                           font_weight=bold
                         }
                         style(column)={
                           background=cxA9CBD1
                           foreground=black
                           font_weight=bold
                         }
                         width=30;

  define criteria1_n   / display 'criteria1_n'   format=8.;
  define criteria1_pct / display '%'             format=6.2;
  define criteria2_n   / display 'criteria2_n'   format=8.;
  define criteria2_pct / display '%'             format=6.2;
  define criteria3_n   / display 'criteria3_n'   format=8.;
  define criteria3_pct / display '%'             format=6.2;
  define criteria4_n   / display 'criteria4_n'   format=8.;
  define criteria4_pct / display '%'             format=6.2;
  define criteria5_n   / display 'criteria5_n'   format=8.;
  define criteria5_pct / display '%'             format=6.2;
run;

/* ────────────────  Valid GA  ──────────────── */
  ods excel options(sheet_name="Valid GA");

  title  "Fetuses with Valid Gestational Age (LB,SB,DELIV: 20~45; other: <20 wk)";
  title2  "Data period: &start_yr to &end_yr | Generated on: &today";

proc report data=Valid_GA nowd headline headskip;
	column OUTCOME count percent;
 	define _ALL_ / style(header)={
                           background=cx3F6E76
                           foreground=white
                           font_weight=bold
                       };
	define OUTCOME   / display    ' '
										style(header)={
										background=cx3F6E76
										foreground=white
										font_weight=bold
										}
										style(column)={
										background=cxA9CBD1
										foreground=black
										font_weight=bold
										};
	define count      / analysis sum 'n'  format=comma12.;
	define percent    / analysis sum '%'  format=6.2;
	compute after;
	OUTCOME = 'Total';
	endcomp;
	rbreak after / summarize;
run;
/* ────────────────  Flow ──────────────── */

 ods excel options(sheet_name="Flow chart");
title  "Flow Chart";
title2 "Data period: &start_yr to &end_yr | Generated on: &today";

proc report data=flow nowd
     style(report)={frame=box rules=all bordercolor=black borderwidth=1px};
  columns Label N;
	define _ALL_ / style(header)={
	                   background=cx3F6E76
	                   foreground=white
	                   font_weight=bold
	               };

  define Label / display " ";
  define n        / display "N";
run;

/* ────────────────  Cohort info ──────────────── */
 ods excel options(sheet_name="Cohort info");
title  "Pregnancy Summary Report";
title2 "Data period: &start_yr to &end_yr | Generated on: &today";

proc report data=combined_summary nowd
     style(report)={frame=box rules=all bordercolor=black borderwidth=1px};
  columns category n;

  define category / display "Category"
        style(header)={background=cx3F6E76 foreground=white font_weight=bold}
        style(column)={just=left};
  define n        / display "Count"
        style(header)={background=cx3F6E76 foreground=white font_weight=bold}
        style(column)={just=right};

  compute category;
    if category in (
      "EVER-PREGNANT WOMEN BY NUMBER OF PREGNANCIES",
      "TOTAL PREGNANCIES",
      "TOTAL FETUSES"
    ) then
      call define(_row_, "style",
                  'style={background=cxA9CBD1 foreground=black font_weight=bold}');
  endcomp;
run;

/* ────────────────   ──────────────── */
ods excel close;

%mend; 
