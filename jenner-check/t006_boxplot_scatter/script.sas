/* Adapted from sas_full_code.sas (Sales & Production Analysis Dashboard).
   Original reads production.xlsx and customers.xlsx via PROC IMPORT from
   absolute local paths. Here both are supplied as inline sample data drawn
   from the repo's own workbooks so the outlier-flag DATA step, the
   segment-spend PROC SQL + PROC SGPLOT vbar, the PROC SGPLOT vbox, and the
   PROC SGPLOT scatter all run unmodified -- covering the two SGPLOT
   statement types (vbox, scatter) the other bundles in this PR don't touch.
   Two production rows have Output pushed high so the boxplot has both
   outlier_flag groups to compare. */

data work.production;
    infile datalines dsd dlm='|' truncover;
    length MachineID $10 Timestamp $20 Output $10 RuntimeHours $10 DowntimeMin $10;
    input MachineID $ Timestamp $ Output $ RuntimeHours $ DowntimeMin $ TemperatureC PressureBar;
    datalines;
M001|02.01.2025:08:00|89|7,75|11|21.3|1.2011
M002|03.01.2025:08:00|99|8,19|26|24.9|1.1136
M003|04.01.2025:08:00|134|7,26|16|22.8|1.4285
M004|05.01.2025:08:00|110|8,56|111|24.4|1.0478
M005|06.01.2025:08:00|118|7,68|64|31.1|1.4720
M006|07.01.2025:08:00|131|7,62|87|21.2|1.3186
M007|08.01.2025:08:00|120|7,02|47|28.4|1.4838
M008|09.01.2025:08:00|120|7,75|58|29.7|1.0730
M009|10.01.2025:08:00|113|8,43|85|27.3|1.3214
M010|11.01.2025:08:00|83|8,91|119|21.7|1.2522
M011|12.01.2025:08:00|83|8,60|5|23.5|1.4563
M012|13.01.2025:08:00|114|8,04|12|23.4|1.0666
M013|14.01.2025:08:00|114|7,49|17|20.4|1.1087
M014|15.01.2025:08:00|97|7,89|46|29.1|1.0186
M015|16.01.2025:08:00|97|8,55|56|26.8|1.0101
M016|17.01.2025:08:00|100|7,96|4|29.1|1.3990
M017|18.01.2025:08:00|95|8,68|92|29.6|1.0807
M018|19.01.2025:08:00|89|8,22|117|21.9|1.0361
M019|20.01.2025:08:00|220|7,30|65|31.5|1.4487
M020|21.01.2025:08:00|15|8,96|52|26.4|1.4042
;
run;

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
;
run;

/* --- Clean Production Data & Feature Engineering --- */
data work.production_clean;
    set work.production;
    Timestamp = input(Timestamp, anydtdtm.);
    format Timestamp datetime20.;
    RuntimeHours = input(translate(RuntimeHours, '.', ','), best12.);
    DowntimeMin = input(translate(DowntimeMin, '.', ','), best12.);
    Output = input(translate(Output, '.', ','), best12.);
    if RuntimeHours > 0 then UptimePct = (RuntimeHours*60 - DowntimeMin) / (RuntimeHours*60);
    else UptimePct = .;
    if UptimePct < 0 then UptimePct = .;
    SaleDate = datepart(Timestamp);
    format SaleDate yymmdd10.;
    MachineNum = input(substr(MachineID,2), 8.);
    MachineGroup = catx("-", put(int((MachineNum-1)/20)*20+1,3.), put(int((MachineNum-1)/20)*20+20,3.));
run;

/* ---  Clean Customers Data --- */
data work.customers_clean;
    set work.customers;
    JoinDate = input(JoinDate, ddmmyy10.);
    LastPurchaseDate = input(LastPurchaseDate, ddmmyy10.);
    DaysSinceLastPurchase = today() - LastPurchaseDate;
run;

/* ---  Outlier Detection  --- */
proc means data=work.production_clean noprint; var Output; output out=stats_output mean=mean_out std=std_out; run;
data work.prod_outliers;
    if _n_=1 then set stats_output;
    set work.production_clean;
    z_output = (Output - mean_out)/std_out;
    outlier_flag = (abs(z_output) > 3);
run;

/* ---  Segment Spend VBAR --- */
proc sql; create table segment_spend as select Segment, avg(TotalSpend) as AvgCustomerSpend from work.customers_clean group by Segment; quit;
proc sgplot data=segment_spend; vbar Segment / response=AvgCustomerSpend datalabel fillattrs=(color=CX2CA02C); xaxis label="Customer Segment"; yaxis label="Avg Customer Spend"; title "Average Customer Spend by Segment"; run;

/* ---  Boxplot  --- */
proc sgplot data=work.prod_outliers;
    vbox Output / category=outlier_flag fillattrs=(color=CX00A9E0) lineattrs=(thickness=2 color=black);
    xaxis label="Outlier Flag";
    yaxis label="Output (units)";
    title "Boxplot of Output by Outlier Flag";
run;

/* ---  Streudiagramm  --- */
proc sgplot data=work.prod_outliers;
    scatter x=TemperatureC y=PressureBar / group=outlier_flag;
    xaxis label="Temperature (C)";
    yaxis label="Pressure (Bar)";
    keylegend / title="Outlier Flag";
    title "Scatter Plot: Pressure vs Temperature by Outlier Flag";
run;
