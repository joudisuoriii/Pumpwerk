# Sales & Production Analysis Dashboard

This repository contains SAS code and Excel data for analyzing sales and production data. The goal is to create and visualize daily sales summaries, heatmaps, outlier analyses and customer segmentations.

## Project Contents

**Excel files:**
- `sales.xlsx` – sales data
- `production.xlsx` – production data
- `customers.xlsx` – customer data

**SAS code:**
- `daily_sales_summary.sas` – daily sales summaries
- `heatmap_visualization.sas` – heatmaps for revenue and uptime
- `dashboard.sas` – dashboard visualizations by region
- `outlier_detection.sas` – detection of production outliers
- `customer_clustering.sas` – customer segmentation and cluster analysis
- `segment_spend.sas` – analysis of customer spend by segment
- `visualizations.sas` – boxplots and scatterplots

## How It Works

1. **Data cleaning:** Raw data from Excel is cleaned and consistently formatted (dates, numbers, flags).
2. **Summary:** Daily sales figures and aggregated production data are merged.
3. **Heatmaps:** Visualization of total revenue and average uptime per region and machine group.
4. **Dashboard:** Bar charts for total revenue, average output, average uptime and average customer spend by region.
5. **Outlier detection:** Identification of extreme values in production data (z-score > 3).
6. **Customer clustering:** Standardization of customer data and cluster analysis (3 groups).
7. **Segment visuals:** Average spend per customer segment.
8. **Further visualizations:** Boxplots and scatterplots for data analysis.

## Requirements

- SAS 9.4 or higher
- Excel files must be in `.xlsx` format
- All tables must be imported into SAS before the analyses run

## Usage

1. Load the Excel files into the SAS project (`libname` or `PROC IMPORT`).
2. Run the SAS code in this order:
   1. `daily_sales_summary.sas`
   2. `heatmap_visualization.sas`
   3. `dashboard.sas`
   4. `outlier_detection.sas`
   5. `customer_clustering.sas`
   6. `segment_spend.sas`
   7. `visualizations.sas`
3. Results and charts are generated in the SAS output.

## Author

Joudi – Business Informatics student, data analysis & visualization
