# Food Delivery Time Analysis Using SQL Server

## Project Overview

This project focuses on analyzing food delivery operations using Microsoft SQL Server and T-SQL.

The objective is to understand the factors associated with delivery time, evaluate operational performance, identify potentially delayed delivery segments, and develop data-driven business recommendations.

The project follows an end-to-end data analysis workflow, starting from database setup and data import, followed by data quality assessment, data cleaning, exploratory analysis, advanced SQL analysis, business insights, and database optimization.

**Project Type:** SQL Data Analysis  
**Domain:** Food Delivery / E-commerce Operations  
**Database:** Microsoft SQL Server  
**Language:** T-SQL  
**Tool:** SQL Server Management Studio (SSMS)

---

## Business Problem

Food delivery businesses need to maintain efficient delivery operations while providing a good customer experience.

However, delivery times may vary across cities, traffic conditions, weather conditions, delivery distances, vehicle conditions, and multiple-delivery assignments.

The purpose of this project is to analyze delivery data and answer important operational questions:

- Which cities have higher average delivery times?
- How do traffic and weather conditions relate to delivery time?
- Does delivery distance show a relationship with delivery time?
- How do multiple deliveries relate to delivery performance?
- Which delivery segments may require operational attention?
- How can SQL analysis support better business decisions?

---

## Project Objectives

- Import and organize raw datasets in SQL Server.
- Identify missing values, duplicates, and inconsistent records.
- Clean and transform raw data into analysis-ready tables.
- Perform exploratory data analysis using SQL.
- Apply advanced SQL concepts and window functions.
- Identify operational patterns and potentially delayed segments.
- Develop business insights and recommendations.
- Create reusable database objects using Views and Stored Procedures.
- Apply indexing and inspect SQL execution plans.

---

## Dataset Information

The project uses three CSV files:

| Dataset | Records | Columns | Description |
|---|---:|---:|---|
| train.csv | 45,593 | 20 | Training data containing actual delivery times |
| test.csv | 11,399 | 19 | Test data without actual delivery-time labels |
| Sample_Submission.csv | 11,399 | 2 | Reference submission format and sample values |

**Important:** The sample submission file is not ground-truth delivery data. Actual delivery-time analysis is performed using the training dataset.

### Important Dataset Columns

- ID
- Delivery_person_ID
- Delivery_person_Age
- Delivery_person_Ratings
- Restaurant_latitude
- Restaurant_longitude
- Delivery_location_latitude
- Delivery_location_longitude
- Order_Date
- Time_Orderd
- Time_Order_picked
- Weatherconditions
- Road_traffic_density
- Vehicle_condition
- Type_of_order
- Type_of_vehicle
- multiple_deliveries
- Festival
- City
- Time_taken (min) — training dataset target

---

## Tools and Technologies

- Microsoft SQL Server
- SQL Server Management Studio (SSMS)
- T-SQL
- CSV datasets
- GitHub

---

## Project Workflow

### Stage 1: Database Setup and Data Import

- Created the Food_Delivery_Analysis_DB database.
- Imported train.csv, test.csv, and Sample_Submission.csv.
- Verified table structures and record counts.
- Organized the imported data in SQL Server.

**Tables Created:**
- dbo.train
- dbo.test
- dbo.sample_submission

### Stage 2: Data Quality Assessment

Performed data quality checks to understand the condition of the imported datasets.

- Checked record counts and column structures.
- Identified missing and NULL-like values.
- Checked duplicate IDs.
- Examined invalid and inconsistent target values.
- Investigated missing values in important columns.

### Stage 3: Data Cleaning and Transformation

Created clean analytical tables while preserving the original imported tables.

**Clean Tables:**
- dbo.train_clean
- dbo.test_clean
- dbo.sample_submission_clean

Cleaning activities included:

- Removing unwanted leading and trailing spaces.
- Converting missing-value markers into NULL.
- Converting numeric columns into appropriate data types.
- Converting date and time columns.
- Cleaning and converting delivery-time target values.
- Validating cleaned record counts and data types.

### Stage 4: Exploratory Data Analysis (EDA)

Performed exploratory analysis to understand delivery performance and individual operational factors.

Analysis included:

- Overall delivery performance KPIs.
- Delivery time distribution.
- Traffic density analysis.
- Weather condition analysis.
- Straight-line delivery distance analysis.
- Vehicle condition analysis.
- Multiple-delivery analysis.
- Festival versus non-festival analysis.
- City-wise delivery performance.
- Delivery person rating analysis.

### Stage 5: Advanced SQL Analysis

Applied advanced SQL concepts to explore deeper delivery patterns.

Analysis included:

- Daily delivery trends and moving averages.
- City performance ranking.
- Delivery person performance ranking.
- Combined traffic and weather analysis.
- Delivery time quartile analysis using NTILE().
- Above-average delivery time identification.
- City-wise delivery time contribution.
- Vehicle condition performance ranking.

**SQL Concepts Used:**

- Common Table Expressions (CTEs)
- Window Functions
- RANK()
- DENSE_RANK()
- NTILE()
- Moving Averages
- Aggregate Window Functions
- CROSS JOIN
- Percentage Contribution Analysis

### Stage 6: Business Insights and Recommendations

Translated SQL analysis into business-oriented questions and recommendations.

Business analysis included:

- Overall delivery performance.
- Traffic-related delivery patterns.
- Weather-related delivery patterns.
- Distance-related delivery patterns.
- Multiple-delivery performance.
- City-wise operational performance.
- Delivery ratings analysis.
- High-priority traffic and weather segments.

Potential business improvement areas:

- Investigate traffic conditions associated with longer delivery times.
- Review weather-related operational challenges.
- Examine cities with higher average delivery times.
- Review multiple-delivery assignments and workload.
- Monitor high-priority traffic and weather combinations.
- Further investigate delivery zones with consistently longer delivery times.

Final recommendations should be interpreted using the actual query results.

### Stage 7: SQL Views, Stored Procedures, Indexing and Performance

Created reusable database objects and examined query performance.

**Views Created:**
- v_Daily_Delivery_Summary
- v_City_Delivery_Performance
- v_Traffic_Weather_Summary

**Stored Procedures Created:**
- usp_Get_City_Delivery_Performance
- usp_Get_High_Delivery_Time_Orders

**Nonclustered Indexes Created:**
- IX_train_clean_Order_Date
- IX_train_clean_City
- IX_train_clean_Traffic_Weather

**Performance Analysis:**

- Inspected Actual Execution Plans.
- Used SET STATISTICS IO ON.
- Used SET STATISTICS TIME ON.
- Reviewed query execution operators and performance statistics.

---

## Database Structure

The project database contains the following tables:

| Table | Purpose |
|---|---|
| dbo.train | Original training dataset |
| dbo.test | Original test dataset |
| dbo.sample_submission | Sample submission dataset |
| dbo.train_clean | Cleaned training dataset |
| dbo.test_clean | Cleaned test dataset |
| dbo.sample_submission_clean | Cleaned sample submission dataset |

Original imported tables were preserved during data cleaning.

---

## Repository Structure

```text
Food-Delivery-Time-Analysis-SQL-Project/
│
├── SQL/
│   ├── Stage_01_Database_Setup.sql
│   ├── Stage_02_Data_Quality_Assessment.sql
│   ├── Stage_03_Data_Cleaning_Transformation.sql
│   ├── Stage_04_Exploratory_Data_Analysis.sql
│   ├── Stage_05_Advanced_SQL_Analysis.sql
│   ├── Stage_06_Business_Insights_Recommendations.sql
│   └── Stage_07_Views_Procedures_Indexing.sql
│
├── Screenshots/
│   ├── Stage_01/
│   ├── Stage_02/
│   ├── Stage_03/
│   ├── Stage_04/
│   ├── Stage_05/
│   ├── Stage_06/
│   └── Stage_07/
│
├── Dataset/
│   ├── train.csv
│   ├── test.csv
│   └── Sample_Submission.csv
│
└── README.md
```

---

## Key Business Questions Answered

1. What is the overall average delivery time?
2. How does delivery performance vary across cities?
3. Which traffic and weather combinations are associated with longer delivery times?
4. How does straight-line distance relate to delivery time?
5. How do multiple deliveries relate to average delivery time?
6. Which delivery-time groups contain the fastest and slowest orders?
7. Which operational segments may require further investigation?
8. How can reusable SQL objects support repeated analysis?

---

## Important Analytical Limitations

- The analysis uses the training dataset because it contains actual delivery-time values.
- The test dataset does not contain actual delivery-time labels.
- Sample submission values must not be treated as actual delivery outcomes.
- Straight-line distance calculated using the Haversine formula is not actual road distance.
- Delivery person rankings do not adjust for route difficulty, workload, or external conditions.
- The analysis identifies observed relationships and does not prove causation.
- The high-priority threshold used in the analysis is an analytical rule, not an official business SLA.
- Moving averages are based on available dates in the dataset.

---

## Project Conclusion

This project demonstrates an end-to-end SQL data analysis workflow using Microsoft SQL Server.

It covers data importing, data quality assessment, data cleaning, exploratory analysis, advanced SQL techniques, business-oriented analysis, database objects, indexing, and execution plan inspection.

The analysis provides a structured way to understand delivery performance and identify operational segments that may require further investigation.

It also demonstrates practical use of SQL concepts that are relevant to entry-level SQL Developer and Data Analyst roles.

---

## Skills Demonstrated

- SQL Server and T-SQL
- Data Import and Validation
- Data Cleaning and Transformation
- Exploratory Data Analysis
- Joins and Subqueries
- CTEs and Window Functions
- Ranking and Analytical Functions
- Business KPI Analysis
- SQL Views and Stored Procedures
- Nonclustered Indexing
- Query Execution Plans
- Performance Analysis
- Business Insights and Recommendations

---

## Author

**Saswat Nayak**

MCA Graduate | Aspiring SQL Developer | Data Analyst

- GitHub: https://github.com/saswatnayak052-lgtm
- LinkedIn: https://linkedin.com/in/saswat-nayak-data-analyst
