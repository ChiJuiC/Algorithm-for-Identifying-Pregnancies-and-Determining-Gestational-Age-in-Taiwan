/* cap input rows for the captured run */
options obs=100;

/* in.* stands in for the pipeline's "in" libname, normally pointed at
   &ROUTE.\01_in on the author's machine (see the top-level driver script). */
libname in "%sysfunc(pathname(work))";

/* Mock in.antenatal: the antenatal-visit claims table %INPATIENT/%OUTPATIENT
   would normally build from NHIRD extracts. Column shape matches exactly what
   %ANTENATAL_VISIT reads. One visit per date/code regime the macro distinguishes. */
data in.antenatal;
	length ID $10 outcome_antenatal $2;
	format event_time yymmdd10.;
	input ID $ event_time :yymmdd10. outcome_antenatal $;
	datalines;
W0001 2022-03-01 6A
W0002 2020-01-01 61
W0003 2010-05-01 41
W0004 2022-06-01 5A
;
run;

/* --- begin: verbatim %ANTENATAL_VISIT macro definition, copied from sas_macros/STEP1.sas --- */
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
/* --- end: verbatim %ANTENATAL_VISIT macro definition --- */
