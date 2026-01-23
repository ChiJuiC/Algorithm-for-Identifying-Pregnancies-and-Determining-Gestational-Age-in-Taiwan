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
%macro step5;
proc sort data=in.final (keep=	 ID del_no delorder birth_ym_m   criteria3 final_: ); 
	by ID FINAL_START FINAL_BDOB; 
run;
data keep  drop;
	set in.final; 
    if (FINAL_GA >= 20 and FINAL_GA <= 45 and FINAL_OUT = "LB") or
       (FINAL_GA >= 0 and FINAL_GA <= 20 and FINAL_OUT = "SA") or
       (FINAL_GA >= 0 and FINAL_GA <= 20 and FINAL_OUT = "AB") or
       (FINAL_GA >= 0 and FINAL_GA <= 20 and FINAL_OUT = "ECT") or
       (FINAL_GA >= 20 and FINAL_GA < 45 and FINAL_OUT = "SB") or
       (FINAL_GA >= 0 and FINAL_GA <= 20 and FINAL_OUT = "TRO") or
       (FINAL_GA >= 0 and FINAL_GA < 45 and FINAL_OUT = "DELIV") or
	   (FINAL_GA = .) then output ; 
	else  delete;
run;

data g1;
	set KEEP  ;
	by ID;
	retain PREG_NO FETAL_NO  group_start;
	if first.ID then do ;
		preg_no=1;
		fetal_no=1;
		group_start=final_start;  /* the first  START  withing the same group*/
	end;
	else do;
         /* If the current START differs from the first START in the group by ?28 days, 
			it is considered the same pregnancy, so the fetus number +1 */
		if (final_start-group_start) <=28 then do;
			fetal_no=fetal_no+1;
		end;
		else do;
             /* if > 28 days, it is considered a new pregnancy, so the pre_no +1 */
			preg_no =preg_no+1;
			fetal_no=1;
			group_start=final_start; /* update the group  start date */
		end;
	end;
	keep 	 ID del_no delorder birth_ym_m   criteria3 final_: preg_no  fetal_no group_start;
run;

proc sql;
   create table G2 as
   select *,
       /* If any record in the group has CRITERIA3 = 1, select the earliest START among them; 
   			otherwise, select the minimum START in the group.*/
       coalesce(min(case when CRITERIA3 = 1 then FINAL_START end), min(FINAL_START)) as LMP format=yymmdd10.,
       max(FINAL_BDOB) as END format=yymmdd10.
   from g1
   group by ID, preg_no;
quit;
data in.LMP;
	retain ID PREG_NO FETAL_NO LMP END OUTCOME BDOB GA;
	format LMP END BDOB yymmdd10.;
   set G2;
   GA = floor((FINAL_BDOB - LMP) / 7);
	BDOB=FINAL_BDOB;
	OUTCOME=FINAL_OUT; 
	drop FINAL_: group_start;
run;
proc sql;
	create table in.LMP as
	select *, max(fetal_no) as FETUS
	from in.lmp
	group by id , preg_no;
quit;
%mend;
