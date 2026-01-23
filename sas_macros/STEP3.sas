
/****************************************************************************************************** 
																 Step 3 Assign Gestational Week

	Estimate gestational week on a hierarchial base then define the LMP:
	ultrasound > anatomic scan > term > antenatal visit > first_trim > second_trim > third_trim > preterm 

	We also label wich STEP the GA is assigned.
	in.preg_start 
******************************************************************************************************/
%macro STEP3;

data in.cohort; /*set earliest start window according to different type of outcomes*/
	set in.birth_7ab;
	format event_time preg_win yymmdd10.;
	if outcome in ("LB", "SB","DELIV") then preg_win=event_time-301;
	else if outcome ="SA"  then preg_win=event_time-133;
	else if outcome ="TRO"  then preg_win=event_time-112;
	else if outcome ="ECT"  then preg_win=event_time-84;
	else if outcome ="AB"  then preg_win=event_time-168;
run; 

data check;
	set in.cohort;
	if preg_win =.;
run;
proc sql undopolicy=none nowarn; /*prenatal exam*/
    create table prenatalcare as 
    select 
        a.*, 
		b.*, b.Preg_start as Preg_start_an, 
		int((a.event_time -  b.Preg_start) / 7) as GA,
		abs(int((a.event_time -  b.Preg_start) / 7)-34) as GA_diff
    from in.cohort as a
    left join in.antenatal as b
        on a.ID = b.ID
		and a.event_time >= b.event_time
		and b.event_time >= a.preg_win
	where b.ID ne ""
	order by ID,event_time,  GA_diff, GA;
quit;
data ult_scan0 ante0;
	set prenatalcare;
	if ult=1 then step=1;
	else if scan =1 then step=2;
	else step=4;
	if ult =1 or scan =1 then output ult_scan0; 
	else if preg_start_an ne . then output ante0;
run;
proc sort data=ante0 out=ante1 nodupkey;
	by ID event_time;
run; 
proc sort data= ult_scan0 out=ult_scan1 nodupkey;
	by ID event_time desending GA;
run; 


proc sql undopolicy=none nowarn; /*term*/
    create table term as 
    select 
        a.*, c.Preg_start,
		c.Preg_start as Preg_start_term format=yymmdd10.,
		c.event_time as term_time format =yymmdd10.,
		int((a.event_time -  c.Preg_start) / 7) as GA,
		3 as step
    from in.cohort as a
    left join in.term as c
        on a.ID = c.ID
		and a.event_time + 7 >= c.event_time
		and a.event_time - 7 <= c.event_time
	where c.ID ne ""
	order by ID,event_time, GA DESC;
quit; 
proc sort data=term out=term1 nodupkey;
	by ID event_time;
run; 

proc sql undopolicy=none nowarn;  /*first_trim*/
    create table first_trim as 
    select 
        a.*, d.Preg_start,
		d.Preg_start as Preg_start_first  format=yymmdd10.,
		d.event_time as first_time format =yymmdd10.,
		int((a.event_time -  d.Preg_start) / 7) as GA,
		5 as step
    from in.cohort as a
    left join in.first_trim as d
        on a.ID = d.ID
		and a.event_time >= d.event_time
		and d.event_time >= a.preg_win
	where d.ID ne ""
	order by ID,event_time, GA DESC;
quit; 

proc sort data=first_trim out=first_trim1 nodupkey;
	by ID event_time;
run; 

proc sql undopolicy=none nowarn; /*second_trim*/
    create table second_trim as 
    select 
        a.*, e.Preg_start,
		e.Preg_start as Preg_start_second format=yymmdd10.,
		e.event_time as second_time format =yymmdd10.,
		int((a.event_time -  e.Preg_start) / 7) as GA,
		6 as step
    from in.cohort as a
    left join in.second_trim as e
        on a.ID = e.ID
		and a.event_time >= e.event_time
		and e.event_time >= a.preg_win
	where e.ID ne ""
	order by ID,event_time, GA DESC;
quit;

proc sort data=second_trim out=second_trim1 nodupkey;
	by ID event_time;
run; 

proc sql undopolicy=none nowarn; /*third_trim*/
    create table third_trim as 
    select 
        a.*, 	f.Preg_start,
		f.Preg_start as Preg_start_third format=yymmdd10.,
		f.event_time as third_time format =yymmdd10.,
		int((a.event_time -  f.Preg_start) / 7) as GA, 
		7 as step
    from in.cohort as a
    left join in.third_trim as f
        on a.ID = f.ID
		and a.event_time >= f.event_time
		and f.event_time >= a.preg_win
	where f.ID ne ""
	order by ID,event_time, GA DESC;
quit;
proc sort data=third_trim out=third_trim1 nodupkey;
	by ID event_time;
run; 

proc sql undopolicy=none nowarn; /*preterm*/
    create table preterm as 
    select 
        a.*, g.Preg_start,
		g.Preg_start as Preg_start_preterm format=yymmdd10.,
		g.event_time as preterm_time format =yymmdd10.,
		int((a.event_time -  g.Preg_start) / 7) as GA,
		8 as step
    from in.cohort as a
    left join in.preterm as g
        on a.ID = g.ID
		and a.event_time + 7 >= g.event_time
		and a.event_time - 7 <= g.event_time
	where g.ID ne ""
	order by ID,event_time, GA DESC;
quit; 

proc sort data=preterm out=preterm1 nodupkey;
	by ID event_time;
run; 

data startdate;
	retain ID outcome event_time preg_start GA;
	set ult_scan1 term1 ante1 first_trim1 second_trim1 third_trim1 preterm1;
	keep id outcome event_time preg_start GA step ult scan preg_start:;
run;
/* hierarchy */
/* ultrasound > anatomic scan > term > antenatal visit > first_trim > second_trim > third_trim > preterm */
proc sort data=startdate;
	by id event_time desending ult desending scan desending preg_start_term desending preg_start_an desending preg_start_first desending preg_start_second desending preg_start_third  desending preg_start_preterm;
	run;

proc sort data=startdate out=startdate1 (keep= id outcome event_time preg_start GA step)nodupkey;
	by id event_time;
run; 

proc sql;
	create table in.preg_start as 
	select a.ID, a.OUTCOME, a.EVENT_TIME, b.PREG_START, b.GA, b.step
	from in.cohort as a
	left join startdate1 as b
	on a.id =b.id and a.outcome=b.outcome and a.event_time=b.event_time
	having ID ne ""
	order by ID,  event_time;
quit;

data in.preg_start;
	set in.preg_start; 
    if (ga >= 20 and ga <= 45 and outcome = "LB") or
       (ga >= 0 and ga <= 20 and outcome = "SA") or
       (ga >= 0 and ga <= 20 and outcome = "AB") or
       (ga >= 0 and ga <= 20 and outcome = "ECT") or
       (ga >= 20 and ga < 45 and outcome = "SB") or
       (ga >= 0 and ga <= 20 and outcome = "TRO") or
       (ga >= 0 and ga < 45 and outcome = "DELIV") or
	   (ga = .) ;
run;

%mend;
