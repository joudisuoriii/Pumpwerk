/* Adapted from sas_full_code.sas (Sales & Production Analysis Dashboard).
   Original reads all three source workbooks via PROC IMPORT from absolute
   local paths. Here sales, production and customers are all supplied as
   inline sample data drawn from the repo's own three workbooks -- customer
   rows picked to match every CustomerID that appears in the sales sample,
   and production timestamps shifted by a day to overlap the sales date
   range -- so the 3-way join and every PROC SGPLOT/PROC SGPANEL dashboard
   visual run unmodified against real joined data. */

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

data work.customers;
    infile datalines dsd dlm='|' truncover;
    length CustomerID $10 JoinDate $10 Segment $10 LastPurchaseDate $10;
    input CustomerID $ JoinDate $ Segment $ TotalSpend Frequency LastPurchaseDate $;
    datalines;
C004|08.10.2020|High|3733|11|13.11.2020
C008|19.03.2020|High|1917|17|28.08.2020
C010|30.06.2020|High|75|40|07.10.2020
C017|20.07.2020|Medium|2594|9|09.05.2021
C021|24.06.2023|Medium|4339|2|15.03.2024
C024|02.03.2023|Medium|3738|19|25.12.2023
C028|25.01.2023|Low|872|15|22.05.2023
C032|05.05.2023|Medium|1843|40|17.11.2023
C035|20.03.2022|Medium|4659|9|02.03.2023
C036|24.12.2021|Low|1845|45|28.12.2021
C040|14.05.2021|Low|2056|42|30.12.2021
C043|02.07.2020|High|3344|2|21.05.2021
C045|08.07.2020|High|1177|40|13.07.2020
C046|05.08.2023|Low|2409|21|27.06.2024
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

/* ---  Clean Customers Data --- */
data work.customers_clean;
    set work.customers;
    JoinDate = input(JoinDate, ddmmyy10.);
    LastPurchaseDate = input(LastPurchaseDate, ddmmyy10.);
    DaysSinceLastPurchase = today() - LastPurchaseDate;
run;

/* ---  Tägliche Verkaufsübersicht --- */
proc sql;
    create table daily_sales_summary as
    select Date, Region, CustomerID, sum(Revenue) as DailyRevenue, sum(UnitsSold) as DailyUnitsSold
    from work.sales_clean
    group by Date, Region, CustomerID;
quit;

/* --- Dashboard Übersicht --- */
proc sql;
    create table dashboard as
    select a.Region, sum(a.DailyRevenue) as TotalRevenue, mean(b.Output) as AvgOutput, mean(b.UptimePct) as AvgUptime, mean(c.TotalSpend) as AvgCustomerSpend
    from daily_sales_summary as a left join work.production_clean as b on a.Date = b.SaleDate
    left join work.customers_clean as c on a.CustomerID = c.CustomerID
    group by a.Region;
quit;

/* --- Dashboard Visualisierung --- */
proc sgplot data=dashboard; vbar Region / response=TotalRevenue datalabel datalabelattrs=(weight=bold) fillattrs=(color=lightblue); xaxis label="Region"; yaxis label="Total Revenue"; title "Total Revenue by Region"; run;
proc sgplot data=dashboard; vbar Region / response=AvgOutput datalabel datalabelattrs=(weight=bold) fillattrs=(color=orange); xaxis label="Region"; yaxis label="Average Output (units)"; title "Average Output by Region"; run;
proc sgplot data=dashboard; vbar Region / response=AvgUptime datalabel datalabelattrs=(weight=bold) fillattrs=(color=yellow); xaxis label="Region"; yaxis label="Average Uptime %"; title "Average Uptime by Region"; run;
proc sgplot data=dashboard; vbar Region / response=AvgCustomerSpend datalabel datalabelattrs=(weight=bold) fillattrs=(color=green); xaxis label="Region"; title "Average Customer Spend by Region"; run;
proc sgpanel data=dashboard; panelby Region / columns=1 spacing=5; vbarparm category=Region response=TotalRevenue / fillattrs=(color=lightblue); vbarparm category=Region response=AvgOutput / fillattrs=(color=orange); vbarparm category=Region response=AvgUptime / fillattrs=(color=yellow); vbarparm category=Region response=AvgCustomerSpend / fillattrs=(color=green); title "Combined Dashboard Metrics by Region"; run;
