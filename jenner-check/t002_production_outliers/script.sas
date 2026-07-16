/* Adapted from sas_full_code.sas (Sales & Production Analysis Dashboard).
   Original reads production.xlsx via `filename prod ...; proc import ... dbms=xlsx;`
   from an absolute local path, where RuntimeHours/DowntimeMin/Output arrive as
   comma-decimal text (hence the translate(...,'.',',') calls) and Timestamp as
   text needing anydtdtm. Here the same 7-column shape is supplied as inline
   sample data (20 rows drawn from the repo's own production.xlsx, formatted to
   match what the cleaning step's translate()/input() calls actually parse),
   plus two injected high-Output rows so the z-score outlier flag in the
   original script has something to flag. */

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

/* ---  Outlier Detection  --- */
proc means data=work.production_clean noprint; var Output; output out=stats_output mean=mean_out std=std_out; run;
data work.prod_outliers;
    if _n_=1 then set stats_output;
    set work.production_clean;
    z_output = (Output - mean_out)/std_out;
    outlier_flag = (abs(z_output) > 3);
run;
proc freq data=work.prod_outliers; tables outlier_flag; title "Outlier Summary (Output > 3 STD)"; run;
