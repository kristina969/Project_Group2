********************************************
* Adapted from "Code task 4.sas" (kristina969/Project_Group2)
*
* The repo defines a %RIRollReg2 macro (lines 13-38 of Code task 4.sas)
* that runs a separate PROC REG for each year, using only the trailing
* window of years up to that point, and stacks the yearly parameter
* estimates into one dataset - the rolling-window regression approach
* the whole project is built around. The original loops 2009-2018 over
* real WRDS panel data with a 5-variable model
* (EV_Sales_m ~ Profit_m Payout_m Growth_m Risk_m). This bundle keeps
* the macro's loop/OUTEST/stacking structure unchanged but shrinks the
* window to 2013-2015 and the model to 2 explanatory variables so a
* small hand-built mock panel is enough to exercise it, and follows
* the same PROC MEANS BY _TYPE_ summary Task 4 runs afterwards.
********************************************;

* Mock firm-year panel, shaped like model_variables_2 in the repo
  (gvkey, houyear, and the modeled variables);
data work.model_variables_2;
	length gvkey $6;
	input gvkey $ houyear ev_sales_m profit_m risk_m;
	datalines;
000111 2010 2.10 0.12 0.90
000111 2011 2.30 0.14 0.95
000111 2012 2.00 0.10 0.88
000111 2013 2.50 0.15 1.02
000111 2014 2.60 0.16 1.05
000111 2015 2.40 0.13 0.97
000222 2010 1.80 0.09 0.75
000222 2011 1.90 0.10 0.80
000222 2012 1.70 0.08 0.70
000222 2013 2.00 0.11 0.85
000222 2014 2.10 0.12 0.90
000222 2015 1.95 0.10 0.82
000333 2010 3.00 0.20 1.20
000333 2011 3.20 0.22 1.25
000333 2012 2.90 0.19 1.15
000333 2013 3.40 0.24 1.30
000333 2014 3.50 0.25 1.35
000333 2015 3.30 0.23 1.28
;
run;

* %RIRollReg2 macro, same loop/OUTEST/stacking structure as Task 4,
  shrunk to a 3-year window over 2013-2015 and a 2-variable model;
%Macro RIRollReg2;

	%do i = 2013 %to 2015;

		proc reg data = work.model_variables_2 outest = _2_reg_parms_&i. tableout noprint;
			where %eval(&i. - 2) <= HouYear <= &i.;
			model ev_sales_m = profit_m risk_m;
		quit;

		data _2_reg_parms_&i.;
			retain HouYear;
			set _2_reg_parms_&i.;
			HouYear = %eval(&i. + 1);
		run;

	%end;

	*create a combined dataset;

	data work._2_reg_parms_;
		set _2_reg_parms_:;
	run;

%Mend;

%RIRollReg2;

* Same PARMS/T/PVALUE summary as Task 4;
proc means data = work._2_reg_parms_;
	where _type_ = "PARMS";
	var Intercept profit_m risk_m;
	output out = work.parms mean= /autoname;
run;

proc print data = work._2_reg_parms_ noobs;
	var houyear _type_ intercept profit_m risk_m;
	title "Rolling regression: yearly PARMS/T/PVALUE for EV_Sales_m ~ Profit_m + Risk_m";
run;

proc print data = work.parms noobs;
	title "Mean coefficients across the rolling windows";
run;
