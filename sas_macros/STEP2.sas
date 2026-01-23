/****************************************************************************************************** 
						Step 2 Deduplicate Outcomes by Temporal and Categorical Rules

	Sort and filter outcomes by clinical priority and time proximity to retain one representative record.
	Prioritize as: LB -- SB -- DELIV -- TRO -- ECT -- SA -- AB, each STEP will be repeated until count is steady
	Repeat times will be print in log.

	final result: in.birth_7AB
******************************************************************************************************/ 


%macro STEP2;
proc sort data=in.LB; by ID event_time; run; 

data in.birth_1LB;
	length outcome $20.;
	set in.LB;
	by ID;
	diff = event_time-lag(event_time);
	if first.ID then diff =.;
	if diff=. or diff>182;
run; 

proc sort data= in.birth_1LB; by ID event_time; run;



%macro SB;


data birth_2SB;
	length outcome $20.;
	set in.birth_1LB in.SB;
run;  
proc sort data=birth_2SB nodup; by ID event_time; run; 

%let old=-1;
%let new= 0;
%let i_SB=0;

%do %while (&old. ne &new.);
	%let  i_SB=%eval (&i_SB.+1);
	%let old= &new. ;
	proc sql noprint;
		select count(*) into :new
		from birth_2SB;
	quit;

data birth_2SB_0;
	set birth_2SB;
	format lag_outcome $5.  lag_event_time yymmdd10.;

	by ID;
	lag_outcome=lag(outcome);
	lag_event_time =lag(event_time);
	diff =event_time-lag_event_time;
	if first.ID then do;
		lag_outcome="";
		lag_event_time =.; 
		diff=.;
	end;
	
	label=0;

	if outcome="LB" then do;
		if lag_outcome="SB" and diff<=182 then label=1;
	end;
	else if outcome="SB" then do;
		if lag_outcome="LB" and diff<=182 then drop=1;
		if lag_outcome="SB" and diff<=168 then drop=1; 
	end;

	if drop ne 1;
run;

data aa;
	set birth_2SB_0;
	if label=1;
run; 

proc sql;
	create table  birth_2SB as
	select a.ID, a.outcome, a.event_time
	from birth_2SB_0 as a
	full join aa as b
	on a.ID=b.ID and a.outcome=b.lag_outcome and a.event_time=b.lag_event_time
	having b.lag_outcome  is null
	order by event_time;
quit;

proc sort data=birth_2SB;
	by ID event_time;
run;
%put note: old=&old. new=&new. Repeat times: &i_SB.;
%end;
proc sort data=birth_2SB out=in.birth_2SB;
	by ID event_time;
run;
%mend;
%SB;
%macro DELIV;
data birth_3DELIV; 
	set  in.birth_2SB   in.deliv;
run; 
proc sort data= birth_3DELIV nodup; 
	by ID event_time;
run; 

%let old=-1;
%let new= 0;
%let i_DELIV=0;
%do %while (&old. ne &new.);
	%let old= &new. ;	%let i_DELIV=%eval (&i_DELIV.+1);
	proc sql noprint;
		select count(*) into :new
		from birth_3DELIV;
	quit;

data birth_3DELIV_0;
	set birth_3DELIV;
	format lag_outcome $5.  lag_event_time yymmdd10.;

	by ID;
	lag_outcome=lag(outcome);
	lag_event_time =lag(event_time);
	diff =event_time-lag_event_time;
	if first.ID then do;
		lag_outcome="";
		lag_event_time =.; 
		diff=.;
	end;

	label=0;

	if outcome="LB" then do;
		if lag_outcome="DELIV" and diff<=168 then label=1;
	end;
	else if outcome="SB" then do;
		if lag_outcome="DELIV" and diff<=168 then label=1;
	end;
	else if outcome="DELIV" then do;
		if lag_outcome="LB" and diff<=182 then drop=1;
		if lag_outcome="SB" and diff<=168 then drop=1; 
		if lag_outcome="DELIV" and diff<=168 then drop=1; 
	end;

	if drop ne 1;
run; 
data aa;
	set birth_3DELIV_0;
	if label=1;
run;

proc sql;
	create table  birth_3DELIV as
	select a.ID, a.outcome, a.event_time
	from birth_3DELIV_0 as a
	full join aa as b
	on a.ID=b.ID and a.outcome=b.lag_outcome and a.event_time=b.lag_event_time
	having b.lag_outcome  is null
	order by event_time;
quit;

proc sort data=birth_3DELIV;
	by ID event_time;
run; 

%put note: old=&old. new=&new. Repeat times: &i_DELIV.;
%end;
proc sort data=birth_3DELIV out= in.birth_3DELIV;
	by ID event_time;
run; 

%mend;
%DELIV;
%macro TRO;
data birth_4TRO; 
	set  in.birth_3DELIV  in.tro; 
run; 
proc sort data= birth_4TRO nodup; 
	by ID event_time; 
run; 

%let old=-1;
%let new= 0;
%let i_TRO=0;

%do %while (&old. ne &new.);
	%let old= &new. ;	%let i_TRO=%eval (&i_TRO.+1);

	proc sql noprint;
		select count(*) into :new
		from birth_4TRO;
	quit;
data birth_4TRO_0;
	set birth_4TRO;
	format lag_outcome $5.  lag_event_time yymmdd10.;

	by ID;
	lag_outcome=lag(outcome);
	lag_event_time =lag(event_time);
	diff =event_time-lag_event_time;
	if first.ID then do;
		lag_outcome="";
		lag_event_time =.; 
		diff=.;
	end;

	label=0;

	if outcome="LB" then do;
		if lag_outcome="TRO" and diff<=70 then label=1;
	end;
	else if outcome="SB" then do;
		if lag_outcome="TRO" and diff<=70 then label=1;
	end;
	else if outcome="DELIV" then do;
		if lag_outcome="TRO" and diff<=70 then label=1;
	end;
	else if outcome="TRO" then do;
		if lag_outcome="LB" and diff<=168 then drop=1;
		if lag_outcome="SB" and diff<=154 then drop=1; 
		if lag_outcome="DELIV" and diff<=154 then drop=1; 
		if lag_outcome="TRO" and diff<=56 then drop=1; 
	end;

	if drop ne 1;
run;

data aa;
	set birth_4TRO_0;
	if label=1;
run; 

proc sql;
	create table  birth_4TRO as
	select a.ID, a.outcome, a.event_time
	from birth_4TRO_0 as a
	full join aa as b
	on a.ID=b.ID and a.outcome=b.lag_outcome and a.event_time=b.lag_event_time
	having b.lag_outcome  is null
	order by event_time;
quit;
proc sort data=birth_4TRO;
	by ID event_time;
run;
%put note: old=&old. new=&new. Repeat times: &i_TRO.;
%end;
proc sort data=birth_4TRO  out= in.birth_4TRO;
	by ID event_time;
run;
%mend;
%TRO;

%macro ECT;
data birth_5ECT;
	set  in.birth_4TRO  in.ect; 
run; 
proc sort data= birth_5ECT nodup; 
	by ID event_time; 
run; 

%let old=-1;
%let new= 0;
%let i_ECT=0;

%do %while (&old. ne &new.);
	%let old= &new. ;	%let i_ECT=%eval (&i_ECT.+1);

	proc sql noprint;
		select count(*) into :new
		from birth_5ECT;
	quit;
data birth_5ECT_0;
	set birth_5ECT;
	format lag_outcome $5.  lag_event_time yymmdd10.;

	by ID;
	lag_outcome=lag(outcome);
	lag_event_time =lag(event_time);
	diff =event_time-lag_event_time;
	if first.ID then do;
		lag_outcome="";
		lag_event_time =.; 
		diff=.;
	end;

	label=0;

	if outcome="LB" then do;
		if lag_outcome="ECT" and diff<=70 then label=1;
	end;
	else if outcome="SB" then do;
		if lag_outcome="ECT" and diff<=70 then label=1;
	end;
	else if outcome="DELIV" then do;
		if lag_outcome="ECT" and diff<=70 then label=1;
	end;
	else if outcome="TRO" then do;
		if lag_outcome="ECT" and diff<=56 then label=1;
	end;
	else if outcome="ECT" then do;
		if lag_outcome="LB" and diff<=168 then drop=1;
		if lag_outcome="SB" and diff<=154 then drop=1; 
		if lag_outcome="DELIV" and diff<=154 then drop=1; 
		if lag_outcome="TRO" and diff<=56 then drop=1; 
		if lag_outcome="ECT" and diff<=56 then drop=1; 
	end;

	if drop ne 1;
run; 

data aa;
	set birth_5ECT_0;
	if label=1;
run;

proc sql;
	create table  birth_5ECT as
	select a.ID, a.outcome, a.event_time
	from birth_5ECT_0 as a
	full join aa as b
	on a.ID=b.ID and a.outcome=b.lag_outcome and a.event_time=b.lag_event_time
	having b.lag_outcome  is null
	order by event_time;
quit; 

proc sort data=birth_5ECT;
	by ID event_time;
run;
%put note: old=&old. new=&new. Repeat times: &i_ECT.;
%end;
proc sort data=birth_5ECT out= in.birth_5ECT;
	by ID event_time;
run;

%mend;
%ECT;

%macro SA;
data birth_6SA; 
	set  in.birth_5ECT   in.sa; 
run; 
proc sort data= birth_6SA nodup;  
	by ID event_time; 
run;

%let old=-1;
%let new= 0;
%let i_SA=0;

%do %while (&old. ne &new.);
	%let old= &new. ; 	%let i_SA=%eval (&i_SA.+1);

	proc sql noprint;
		select count(*) into :new
		from birth_6SA;
	quit;
data birth_6SA_0;
	set birth_6SA;
	format lag_outcome $5.  lag_event_time yymmdd10.;

	by ID;
	lag_outcome=lag(outcome);
	lag_event_time =lag(event_time);
	diff =event_time-lag_event_time;
	if first.ID then do;
		lag_outcome="";
		lag_event_time =.; 
		diff=.;
	end;

	label=0;

	if outcome="LB" then do;
		if lag_outcome="SA" and diff<=56 then label=1;
	end;
	else if outcome="SB" then do;
		if lag_outcome="SA" and diff<=56 then label=1;
	end;
	else if outcome="DELIV" then do;
		if lag_outcome="SA" and diff<=56 then label=1;
	end;
	else if outcome="TRO" then do;
		if lag_outcome="SA" and diff<=42 then label=1;
	end;
	else if outcome="ECT" then do;
		if lag_outcome="SA" and diff<=42 then label=1;
	end;
	else if outcome="SA" then do;
		if lag_outcome="LB" and diff<=168 then drop=1;
		if lag_outcome="SB" and diff<=154 then drop=1; 
		if lag_outcome="DELIV" and diff<=154 then drop=1; 
		if lag_outcome="TRO" and diff<=56 then drop=1; 
		if lag_outcome="ECT" and diff<=56 then drop=1; 
		if lag_outcome="SA" and diff<=42 then drop=1; 
	end;

	if drop ne 1;
run;
data aa;
	set birth_6SA_0;
	if label=1;
run;

proc sql;
	create table  birth_6SA as
	select a.ID, a.outcome, a.event_time
	from birth_6SA_0 as a
	full join aa as b
	on a.ID=b.ID and a.outcome=b.lag_outcome and a.event_time=b.lag_event_time
	having b.lag_outcome  is null
	order by event_time;
quit; 

proc sort data=birth_6SA;
	by ID event_time;
run;
%put note: old=&old. new=&new. Repeat times: &i_SA.;
%end;
proc sort data=birth_6SA out=  in.birth_6SA;
	by ID event_time;
run;

%mend;
%SA;

%macro AB;
data birth_7AB;
	set  in.birth_6SA  in.ab; 
run; 
proc sort data= birth_7AB nodup; 
	by ID event_time; 
run; 

%let old=-1;
%let new= 0;
%let i_AB=0;

%do %while (&old. ne &new.);
	%let old= &new. ; 	%let i_AB=%eval (&i_AB.+1);

	proc sql noprint;
		select count(*) into :new
		from birth_7AB;
	quit;
data birth_7AB_0;
	set birth_7AB;
	format lag_outcome $5.  lag_event_time yymmdd10.;

	by ID;
	lag_outcome=lag(outcome);
	lag_event_time =lag(event_time);
	diff =event_time-lag_event_time;
	if first.ID then do;
		lag_outcome="";
		lag_event_time =.; 
		diff=.;
	end;

	label=0;

	if outcome="LB" then do;
		if lag_outcome="AB" and diff<=70 then label=1;
	end;
	else if outcome="SB" then do;
		if lag_outcome="AB" and diff<=70 then label=1;
	end;
	else if outcome="DELIV" then do;
		if lag_outcome="AB" and diff<=70 then label=1;
	end;
	else if outcome="TRO" then do;
		if lag_outcome="AB" and diff<=56 then label=1;
	end;
	else if outcome="ECT" then do;
		if lag_outcome="AB" and diff<=56 then label=1;
	end;
	else if outcome="SA" then do;
		if lag_outcome="AB" and diff<=56 then label=1;
	end;
	else if outcome="AB" then do;
		if lag_outcome="LB" and diff<=168 then drop=1;
		if lag_outcome="SB" and diff<=154 then drop=1; 
		if lag_outcome="DELIV" and diff<=154 then drop=1; 
		if lag_outcome="TRO" and diff<=56 then drop=1; 
		if lag_outcome="ECT" and diff<=56 then drop=1; 
		if lag_outcome="SA" and diff<=42 then drop=1; 
		if lag_outcome="AB" and diff<=56 then drop=1; 
	end;

	if drop ne 1;
run; 

data aa;
	set birth_7AB_0;
	if label=1;
run; 

proc sql;
	create table  birth_7AB as
	select a.ID, a.outcome, a.event_time
	from birth_7AB_0 as a
	full join aa as b
	on a.ID=b.ID and a.outcome=b.lag_outcome and a.event_time=b.lag_event_time
	having b.lag_outcome  is null
	order by event_time;
quit;  

proc sort data=birth_7AB;
	by ID event_time;
run;
%put note: old=&old. new=&new. Repeat times: &i_AB.;
%end;
proc sort data=birth_7AB out= in.birth_7AB;
	by ID event_time;
run;

%mend;
%AB;
*%put note: Repeat times SB= &i_SB. DELIV=&i_DELIV. TRO=&i_TRO.  ECT=&i_ECT. SA=&i_SA. AB=&i_AB.;
proc freq data= in.birth_7AB;
	table outcome;
run;

%mend;

