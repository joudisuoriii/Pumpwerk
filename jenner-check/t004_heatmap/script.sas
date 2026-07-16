/* Adapted from sas_full_code.sas (Sales & Production Analysis Dashboard).
   Original reads sales.xlsx and production.xlsx via PROC IMPORT from absolute
   local paths. Here both are supplied as inline sample data (15 rows each,
   drawn from the repo's own sales.xlsx / production.xlsx values) so the two
   cleaning DATA steps, the daily-summary and heatmap-join PROC SQL, and both
   PROC SGPLOT heatmaps run unmodified. Production timestamps are shifted by
   one day (Jan 2-16 -> Jan 1-15) to overlap the sales date range, since a
   15-row sample would otherwise join on almost nothing. */

data work.sales;
    infile datalines dsd truncover;
    length Date $10 ProductID $10 Region $10 Promotion $1 CustomerID $10;
    input Date $ ProductID $ UnitsSold Revenue Region $ Promotion $ CustomerID $;
    datalines;
2025-01-01,P001,27,648,East,N,C008
2025-01-02,P002,42,1386,East,N,C045
2025-01-03,P003,20,660,South,N,C024
2025-01-04,P004,43,1419,South,N,C040
2025-01-05,P005,32,672,East,N,C036
2025-01-06,P006,6,216,North,N,C032
2025-01-07,P007,37,703,West,N,C028
2025-01-08,P008,29,522,South,N,C036
2025-01-09,P009,44,748,West,N,C010
2025-01-10,P010,5,60,South,N,C035
2025-01-11,P011,16,624,West,N,C021
2025-01-12,P012,10,220,East,N,C043
2025-01-13,P013,48,672,East,N,C017
2025-01-14,P014,46,736,North,N,C046
2025-01-15,P015,34,884,East,N,C004
;
run;

data work.production;
    infile datalines dsd dlm='|' truncover;
    length MachineID $10 Timestamp $20 Output $10 RuntimeHours $10 DowntimeMin $10;
    input MachineID $ Timestamp $ Output $ RuntimeHours $ DowntimeMin $ TemperatureC PressureBar;
    datalines;
M001|01.01.2025:08:00|89|7,75|11|21.3|1.2011
M002|02.01.2025:08:00|99|8,19|26|24.9|1.1136
M003|03.01.2025:08:00|134|7,26|16|22.8|1.4285
M004|04.01.2025:08:00|110|8,56|111|24.4|1.0478
M005|05.01.2025:08:00|118|7,68|64|31.1|1.4720
M006|06.01.2025:08:00|131|7,62|87|21.2|1.3186
M007|07.01.2025:08:00|120|7,02|47|28.4|1.4838
M008|08.01.2025:08:00|120|7,75|58|29.7|1.0730
M009|09.01.2025:08:00|113|8,43|85|27.3|1.3214
M010|10.01.2025:08:00|83|8,91|119|21.7|1.2522
M011|11.01.2025:08:00|83|8,60|5|23.5|1.4563
M012|12.01.2025:08:00|114|8,04|12|23.4|1.0666
M013|13.01.2025:08:00|114|7,49|17|20.4|1.1087
M014|14.01.2025:08:00|97|7,89|46|29.1|1.0186
M015|15.01.2025:08:00|97|8,55|56|26.8|1.0101
;
run;

/* ---  Clean Sales Data --- */
data work.sales_clean;
    set work.sales;
    Date = input(Date, yymmdd10.);
    format Date yymmdd10.;
    Region = propcase(strip(Region));
    PromotionFlag = (upcase(Promotion)='Y');
    if UnitsSold < 0 then UnitsSold = .;
    if Revenue < 0 then Revenue = .;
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

/* ---  Tägliche Verkaufsübersicht --- */
proc sql;
    create table daily_sales_summary as
    select Date, Region, CustomerID, sum(Revenue) as DailyRevenue, sum(UnitsSold) as DailyUnitsSold
    from work.sales_clean
    group by Date, Region, CustomerID;
quit;

/* --- Daten für Heatmap vorbereiten --- */
proc sql;
    create table heatmap_data as
    select a.Region, b.MachineGroup, sum(a.DailyRevenue) as TotalRevenue, mean(b.UptimePct) as AvgUptime
    from daily_sales_summary as a left join work.production_clean as b on a.Date = b.SaleDate
    group by a.Region, b.MachineGroup;
quit;

/* --- Heatmap-Visualisierung --- */
proc sgplot data=heatmap_data;
    heatmap x=MachineGroup y=Region / colorresponse=TotalRevenue colormodel=(lightblue blue green yellow orange red);
    gradlegend / title="Total Revenue";
    title "Heatmap of Total Revenue per Machine Group & Region";
run;

proc sgplot data=heatmap_data;
    heatmap x=MachineGroup y=Region / colorresponse=AvgUptime colormodel=(red orange yellow green blue);
    gradlegend / title="Average Uptime %";
    title "Heatmap of Machine Uptime per Machine Group & Region";
run;
