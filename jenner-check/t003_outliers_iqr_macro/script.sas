********************************************
* Adapted from "Code Task 3.sas" (kristina969/Project_Group2)
*
* The repo defines an %Outliers macro (lines 113-146 of Code Task 3.sas)
* that corrects (not deletes) mild annual outliers using the classic
* IQR rule: values outside [P25-1.5*IQR, P75+1.5*IQR] get pulled in to
* that boundary. Task 3 calls it on 11 different regression variables
* (at, dvc, Earn, sale, beta, ...) chained one after another. The macro
* definition is copied unchanged - this bundle supplies a small mock
* panel and calls it on one variable (sale) so it can run standalone,
* since the original always runs it inside the full WRDS pipeline.
********************************************;

* Mock firm-year panel with a couple of intentional outliers in sale
  for houyear 2016;
data work.model_variables_2;
	length gvkey $6;
	input gvkey $ houyear sale;
	datalines;
000111 2015 500
000111 2016 520
000222 2015 480
000222 2016 9999
000333 2015 510
000333 2016 505
000444 2015 495
000444 2016 -200
000555 2015 505
000555 2016 515
000666 2015 490
000666 2016 500
;
run;

* %Outliers macro, copied unchanged from Code Task 3.sas;
%MACRO Outliers(var=,yearvar=, dataset=);

	  DATA &dataset;
     	SET &dataset;
	 RUN;

     PROC SORT DATA= &dataset;
        BY &yearvar.;
     RUN;

     PROC MEANS DATA=&dataset. NOPRINT;
        VAR &var.;
        BY &yearvar.;
        OUTPUT OUT=_1_out_ranges p25(&var.)=&var._p25 p75(&var.)=&var._p75;
     RUN;

     DATA &dataset.;
        MERGE &dataset. _1_out_ranges (KEEP= &yearvar. &var._p25 &var._p75);
        BY &yearvar.;
     RUN;



     DATA &dataset. (DROP= &var._p25 &var._p75);
        SET &dataset.;
        IQR = &var._p75-&var._p25;

        IF &var. < &var._p25-1.5 * IQR THEN &var._m = &var._p25-1.5*IQR;
		ELSE IF &var. > &var._p75+1.5 * IQR THEN &var._m = &var._p75+1.5*IQR;
		ELSE &var._m = &var.;
     RUN;

%MEND;

* Macro execution against the mock panel, same call shape as Task 3;
%Outliers(var = sale, yearvar=houyear, dataset=work.model_variables_2);

proc print data = work.model_variables_2 noobs;
	var gvkey houyear sale sale_m iqr;
	title "Sale before/after IQR-based outlier correction";
run;
