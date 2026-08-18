********************************************
* Adapted from "Code Task 2.sas" (kristina969/Project_Group2)
*
* Task 2 computes CAPM betas via a WRDS RSUBMIT macro, matches each
* firm's SIC code to a Fama-French 48 industry via the %FFI48 macro,
* keeps only industries 21-30, then reports N/mean/median/std of beta
* by year and transposes the result for XLSX export (lines 124-240).
* This bundle keeps the SIC match, the 21<=FFI48<=30 filter, the
* PROC MEANS-by-year summary and the PROC TRANSPOSE step unchanged,
* substituting a small inline FFI48 lookup (built from this repo's own
* Siccodes48.txt ranges, same as bundle t001) and mock CAPM-beta rows
* in place of the WRDS RSUBMIT / compd.secm / ff.factors_monthly pull.
********************************************;

* Inline FFI48 lookup for bands 21-23, from this repo's Siccodes48.txt;
data work.ffi48_lookup;
	length sic 8 ffi48 8;
	input sic_lo sic_hi ffi48;
	do sic = sic_lo to sic_hi;
		output;
	end;
	drop sic_lo sic_hi;
	datalines;
3510 3519 21
3520 3529 21
3612 3612 22
3620 3629 22
3711 3711 23
3713 3713 23
;
run;

* Mock CAPM betas by firm-year, shaped like __capm_beta_compustat in
  Task 2 after PROC DOWNLOAD;
data work.betas_raw;
	length gvkey $6;
	input gvkey $ datadate :yymmdd10. sic beta;
	format datadate ddmmyy10.;
	datalines;
001234 2016-06-30 3510 1.05
001234 2017-06-30 3510 1.12
005678 2016-06-30 3620 0.88
005678 2017-06-30 3620 0.91
009012 2016-06-30 3711 1.30
009012 2017-06-30 3711 1.25
013456 2016-06-30 3520 0.95
017890 2016-06-30 2011 1.60
;
run;

proc sort data = work.betas_raw;
	by sic datadate;
run;

* Match FFI48 codes to the betas, same join shape as Task 2;
proc sql;
	create table work.matched_betas as
	select	a.*,
			b.FFI48

	from	work.betas_raw a
	join	work.ffi48_lookup b

	on a.sic = b.sic;
quit;

proc sort data = work.matched_betas;
	by gvkey datadate;
run;

* Retain only industries 21-30, add month/year, same as Task 2;
data work.betas;
	set work.matched_betas;
	if 21 <= FFI48 <= 30;
	month = month(datadate);
	year = year(datadate);
run;

* Descriptive statistics by year, same PROC MEANS/PROC TRANSPOSE as
  Task 2;
proc means data=work.betas N mean median std;
	var beta;
	class year;
	OUTPUT OUT= work.descriptive_statistics_betas;
run;

PROC TRANSPOSE DATA=work.descriptive_statistics_betas
	OUT=work.descriptive_statistics_betas_t;
	BY year;
	id _stat_;
	VAR beta;
RUN;

proc print data = work.descriptive_statistics_betas_t noobs;
	title "Transposed CAPM-beta descriptive statistics by year, FFI48 21-30";
run;
