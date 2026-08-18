********************************************
* Adapted from "Code Task 1.sas" (kristina969/Project_Group2)
*
* The repo defines a %Winsorize macro (lines 208-234 of Code Task 1.sas)
* that caps a variable annually at its 1st/99th percentile within each
* year, used there on earnings-per-share and accrual variables before
* the rolling regression. The macro definition is copied verbatim - only
* a small mock panel dataset and macro calls are added here to exercise
* it, since the original repo defines the macro but never runs it in
* isolation from the full WRDS pipeline.
********************************************;

* Mock firm-year panel, shaped like the earnings variables the repo
  winsorizes (Earn_share by houyear);
data work.panel;
	length gvkey $6;
	input gvkey $ houyear earn_share;
	datalines;
000111 2015 1.20
000111 2016 1.35
000222 2015 0.85
000222 2016 -45.00
000333 2015 2.10
000333 2016 2.05
000444 2015 1.05
000444 2016 0.95
000555 2015 88.00
000555 2016 1.15
000666 2015 1.40
000666 2016 1.30
;
run;

* %Winsorize macro, copied unchanged from Code Task 1.sas;
%MACRO Winsorize(var=,yearvar=, dataset=);

     PROC SORT DATA= &dataset;
        BY &yearvar.;
     RUN;

     PROC MEANS DATA=&dataset. P1 P99 NOPRINT;
        VAR &var.;
        BY &yearvar.;
        OUTPUT OUT=_1_win_ranges p1(&var)=&var._p1 p99(&var.)=&var._p99;
     RUN;

     DATA &dataset.;
        MERGE &dataset. _1_win_ranges (KEEP= &yearvar. &var._p1 &var._p99);
        BY &yearvar.;
     RUN;

     DATA &dataset. (DROP= &var._p1 &var._p99 );
        SET &dataset.;

        IF      not(missing(&var.)) AND &var. < &var._p1  THEN &var._w = &var._p1;
        ELSE IF not(missing(&var.)) AND &var. > &var._p99 THEN &var._w = &var._p99;
        ELSE    &var._w = &var.;

     RUN;

%MEND;

* Macro execution against the mock panel, same call shape as Task 1;
%Winsorize(var = earn_share, yearvar=houyear, dataset=work.panel);

proc print data = work.panel noobs;
	var gvkey houyear earn_share earn_share_w;
	title "Earnings-per-share before/after annual winsorization";
run;

proc means data = work.panel n mean min max;
	class houyear;
	var earn_share earn_share_w;
	title "Descriptive stats: raw vs. winsorized earn_share, by year";
run;
