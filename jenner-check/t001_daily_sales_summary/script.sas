/* Adapted from sas_full_code.sas (Sales & Production Analysis Dashboard).
   Original reads sales.xlsx via `filename sale ...; proc import ... dbms=xlsx;`
   from an absolute local path. Here the same 7-column shape is supplied as
   inline sample data (20 rows drawn from the repo's own sales.xlsx values,
   dates written as text to match the script's own yymmdd10. parse) so the
   cleaning DATA step and the daily-summary PROC SQL run unmodified. */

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
2025-01-16,P016,31,1240,North,N,C029
2025-01-17,P017,13,455,South,N,C005
2025-01-18,P018,4,80,West,N,C002
2025-01-19,P019,4,72,South,N,C019
2025-01-20,P020,12,444,North,N,C046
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

/* ---  Tägliche Verkaufsübersicht --- */
proc sql;
    create table daily_sales_summary as
    select Date, Region, CustomerID, sum(Revenue) as DailyRevenue, sum(UnitsSold) as DailyUnitsSold
    from work.sales_clean
    group by Date, Region, CustomerID;
quit;

proc print data=daily_sales_summary;
    title "Daily Sales Summary";
run;
