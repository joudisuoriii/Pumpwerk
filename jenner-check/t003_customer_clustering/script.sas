/* Adapted from sas_full_code.sas (Sales & Production Analysis Dashboard).
   Original reads customers.xlsx via `filename cust ...; proc import ... dbms=xlsx;`
   from an absolute local path. Here the same 6-column shape is supplied as
   inline sample data (30 rows drawn from the repo's own customers.xlsx values,
   dates written as text in dd.mm.yyyy to match the script's own ddmmyy10.
   parse) so the cleaning step and the PROC STANDARD / PROC FASTCLUS
   segmentation run unmodified. */

data work.customers;
    infile datalines dsd dlm='|' truncover;
    length CustomerID $10 JoinDate $10 Segment $10 LastPurchaseDate $10;
    input CustomerID $ JoinDate $ Segment $ TotalSpend Frequency LastPurchaseDate $;
    datalines;
C001|03.07.2022|High|1988|36|17.02.2023
C002|25.12.2022|Low|3903|29|11.04.2023
C003|28.05.2021|Low|1664|21|09.10.2021
C004|08.10.2020|High|3733|11|13.11.2020
C005|25.10.2022|Medium|2981|45|06.05.2023
C006|29.06.2023|Medium|2879|7|20.06.2024
C007|16.12.2020|Low|4320|49|01.10.2021
C008|19.03.2020|High|1917|17|28.08.2020
C009|19.01.2021|Medium|422|35|06.08.2021
C010|30.06.2020|High|75|40|07.10.2020
C011|05.10.2020|Low|859|21|26.01.2021
C012|07.01.2022|High|2723|31|26.12.2022
C013|05.02.2020|High|2904|4|19.07.2020
C014|04.07.2021|Medium|4078|12|30.12.2021
C015|01.09.2021|High|3146|23|29.05.2022
C016|13.06.2023|High|3711|2|15.12.2023
C017|20.07.2020|Medium|2594|9|09.05.2021
C018|02.12.2022|Medium|1861|35|21.09.2023
C019|07.06.2023|Medium|1909|19|21.01.2024
C020|26.12.2020|Medium|4191|35|28.09.2021
C021|24.06.2023|Medium|4339|2|15.03.2024
C022|03.06.2020|Low|3032|35|23.01.2021
C023|22.07.2021|Medium|4843|31|13.11.2021
C024|02.03.2023|Medium|3738|19|25.12.2023
C025|12.11.2022|High|4763|4|29.05.2023
C026|16.07.2020|High|125|18|18.03.2021
C027|22.08.2021|Medium|2497|38|20.11.2021
C028|25.01.2023|Low|872|15|22.05.2023
C029|04.10.2020|Low|4076|45|29.01.2021
C030|02.06.2022|Low|761|44|12.12.2022
;
run;

/* ---  Clean Customers Data --- */
data work.customers_clean;
    set work.customers;
    JoinDate = input(JoinDate, ddmmyy10.);
    LastPurchaseDate = input(LastPurchaseDate, ddmmyy10.);
    DaysSinceLastPurchase = today() - LastPurchaseDate;
run;

/* --- Customer Clustering  —--*/
proc standard data=work.customers_clean mean=0 std=1 out=work.cust_std; var TotalSpend Frequency DaysSinceLastPurchase; run;

/* **** ( PROC FASTCLUS و VAR) */
/* NOTE: the original single-statement form here
   (`proc fastclus ... seed=12345 var TotalSpend ...; run;`) omits the
   semicolon PROC FASTCLUS requires before a VAR statement -- SAS 9.4 treats
   VAR as its own statement, not a PROC-statement option (SAS 9.4 Procedures
   Guide, "The FASTCLUS Procedure: Syntax"). Split unchanged into the two
   statements SAS expects; the options and variable list are exactly as
   written upstream. */
proc fastclus data=work.cust_std maxclusters=3 out=work.customers_cluster seed=12345;
    var TotalSpend Frequency DaysSinceLastPurchase;
run;

proc means data=work.customers_cluster; class cluster; var TotalSpend Frequency DaysSinceLastPurchase; title "Customer Cluster Characteristics"; run;
