********************************************
* Adapted from "Code Task 1.sas" (kristina969/Project_Group2)
*
* Original flow: build a 1..9999 SIC lookup table, run it through the
* WRDS %FFI48 macro (%include '.../Macro FFI48.sas', not vendored in
* this repo) to attach a Fama-French 48 industry code to each SIC value,
* then keep only firms whose FFI48 code falls in 21-30 (the industry
* band this project studies: Machinery, Electrical Equipment, Autos,
* Aircraft, Shipbuilding, Defense, Precious Metals, Mining, Coal, Oil).
*
* Substitution for Jenner: the WRDS macro and the remote COMPUSTAT
* download (RSUBMIT to wrds.wharton.upenn.edu) are replaced with a
* small inline FFI48 lookup built directly from the repo's own
* Siccodes48.txt ranges for bands 21-24, and a handful of mock FUNDA-
* style firm-year rows shaped like the columns the original KEEP=
* list selects (GVKEY IID DATADATE FYEAR SICH ... SALE). The
* SIC-matching join, the 21<=FFI48<=30 filter, and PROC CONTENTS /
* PROC SORT NODUPKEYS checks are otherwise unchanged from Task 1.
********************************************;

* Inline FFI48 lookup for bands 21-24, taken from this repo's own
  Siccodes48.txt (Machinery, Electrical Equipment, Autos, Aircraft);
data work.ffi48_lookup;
	length sich 8 ffi48 8;
	input sich_lo sich_hi ffi48;
	do sich = sich_lo to sich_hi;
		output;
	end;
	drop sich_lo sich_hi;
	datalines;
3510 3519 21
3520 3529 21
3530 3539 21
3540 3549 21
3550 3559 21
3560 3569 21
3580 3589 21
3612 3612 22
3613 3613 22
3620 3629 22
3690 3699 22
3711 3711 23
3713 3713 23
3714 3714 23
3716 3716 23
3720 3720 24
3721 3721 24
3723 3724 24
3725 3725 24
3728 3729 24
;
run;

* Mock FUNDA-style firm-year rows, shaped like the KEEP= list in
  Task 1 (GVKEY IID DATADATE FYEAR SICH CSHO PRCC_F IB SPI ... SALE);
data work.funda;
	length gvkey $6 iid $3;
	input gvkey $ iid $ datadate :yymmdd10. fyear sich csho prcc_f ib spi sale;
	format datadate ddmmyy10.;
	datalines;
001234 01 2015-12-31 2015 3510 120.5 45.20 15.2 0.5 890.0
001234 01 2016-12-31 2016 3510 121.0 48.10 17.8 0.0 910.4
005678 01 2015-12-31 2015 3620 60.2 22.75 4.1 0.2 210.6
005678 01 2016-12-31 2016 3620 61.0 24.10 5.0 0.0 225.9
009012 01 2015-12-31 2015 3711 300.0 55.30 30.5 1.1 4500.0
009012 01 2016-12-31 2016 3711 305.5 58.00 33.2 0.0 4720.3
013456 01 2015-12-31 2015 3721 150.8 66.40 12.0 0.0 1600.0
017890 01 2015-12-31 2015 2011 80.0 15.00 3.2 0.0 500.0
;
run;

proc sort data = work.funda;
	by gvkey datadate;
run;

* Attach the FFI48 code to each firm-year via its SIC (sich), exactly
  as Task 1 joins homework.funda to homework.matching on sich = sich;
proc sql;
	create table work.matched as
	select	a.*,
			b.FFI48

	from	work.funda a
	join	work.ffi48_lookup b

	on a.sich = b.sich;
quit;

proc sort data = work.matched;
	by gvkey datadate FFI48;
run;

* Retain only the companies with industry Code 21:30, same filter as
  Task 1;
data work.funda_industry;
	set work.matched;
	if 21 <= FFI48 <= 30;
run;

* Inspect dataset, same PROC CONTENTS check as Task 1;
proc contents data = work.funda_industry order = varnum;
run;

* Check for duplicates, same PROC SORT NODUPKEY check as Task 1;
proc sort data = work.funda_industry out = work.dupcheck nodupkey;
	by gvkey datadate;
run;

proc print data = work.funda_industry noobs;
	var gvkey iid datadate sich ffi48 sale;
	title "Firms matched to FFI48 industries 21-30";
run;

proc freq data = work.funda_industry;
	tables ffi48;
	title "Firm-year counts by FFI48 industry";
run;
