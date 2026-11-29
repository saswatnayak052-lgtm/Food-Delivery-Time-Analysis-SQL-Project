
/*
============================================================
PROJECT: FOOD DELIVERY TIME ANALYSIS
DATABASE: Food_Delivery_Analysis_DB
TOOL: Microsoft SQL Server / SSMS

STAGE 1: DATABASE SETUP AND DATA IMPORT VALIDATION

OBJECTIVES:
1. Create the project database if it does not exist.
2. Validate all three imported CSV datasets.
3. Verify record counts.
4. Inspect table structures and sample records.

SOURCE DATASETS:
- train.csv
- test.csv
- Sample_Submission.csv

IMPORTED TABLES:
- dbo.train
- dbo.test
- dbo.sample_submission

IMPORTANT:
Original imported data will be preserved.
Data cleaning will be performed in later stages.
============================================================
*/


/*----------------------------------------------------------
SECTION 1: DATABASE CREATION
Purpose: Create the database if it does not exist.
----------------------------------------------------------*/

IF DB_ID('Food_Delivery_Analysis_DB') IS NULL
BEGIN
    CREATE DATABASE Food_Delivery_Analysis_DB;
    PRINT 'Food Delivery database created successfully.';
END
ELSE
BEGIN
    PRINT 'Food Delivery database already exists.';
END;
GO


/*----------------------------------------------------------
SECTION 2: SELECT PROJECT DATABASE
Purpose: Set the active database.
----------------------------------------------------------*/

USE Food_Delivery_Analysis_DB;
GO


/*----------------------------------------------------------
SECTION 3: IMPORTED TABLE VALIDATION
Purpose: Check whether all three imported tables exist.
----------------------------------------------------------*/

SELECT
    SCHEMA_NAME(schema_id) AS Schema_Name,
    name AS Table_Name
FROM sys.tables
WHERE name IN (
    'train',
    'test',
    'sample_submission'
)
ORDER BY name;
GO


/*----------------------------------------------------------
SECTION 4: RECORD COUNT VALIDATION
Purpose: Verify the number of records in each table.
----------------------------------------------------------*/

SELECT
    'train' AS Table_Name,
    COUNT(*) AS Total_Records
FROM dbo.train

UNION ALL

SELECT
    'test',
    COUNT(*)
FROM dbo.test

UNION ALL

SELECT
    'sample_submission',
    COUNT(*)
FROM dbo.sample_submission;
GO


/*----------------------------------------------------------
SECTION 5: TRAIN DATA STRUCTURE
Purpose: Inspect columns and data types in train.
----------------------------------------------------------*/

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'train'
ORDER BY ORDINAL_POSITION;
GO


/*----------------------------------------------------------
SECTION 6: TEST DATA STRUCTURE
Purpose: Inspect columns and data types in test.
----------------------------------------------------------*/

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'test'
ORDER BY ORDINAL_POSITION;
GO


/*----------------------------------------------------------
SECTION 7: SAMPLE SUBMISSION STRUCTURE
Purpose: Inspect the sample submission columns.
----------------------------------------------------------*/

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'sample_submission'
ORDER BY ORDINAL_POSITION;
GO


/*----------------------------------------------------------
SECTION 8: TRAIN DATA PREVIEW
Purpose: Display the first 10 training records.
----------------------------------------------------------*/

SELECT TOP 10 *
FROM dbo.train;
GO


/*----------------------------------------------------------
SECTION 9: TEST DATA PREVIEW
Purpose: Display the first 10 testing records.
----------------------------------------------------------*/

SELECT TOP 10 *
FROM dbo.test;
GO


/*----------------------------------------------------------
SECTION 10: SAMPLE SUBMISSION PREVIEW
Purpose: Display the first 10 sample submission records.
----------------------------------------------------------*/

SELECT TOP 10 *
FROM dbo.sample_submission;
GO


/*----------------------------------------------------------
END OF STAGE 1

EXPECTED RECORD COUNTS:
train              = 45,593
test               = 11,399
sample_submission  = 11,399

Proceed to Stage 2 after validating the results.
============================================================
*/

/*
============================================================
PROJECT: FOOD DELIVERY TIME ANALYSIS
DATABASE: Food_Delivery_Analysis_DB
TOOL: Microsoft SQL Server / SSMS

STAGE 2: DATA QUALITY ASSESSMENT

OBJECTIVES:
1. Identify missing and NULL-like values.
2. Detect duplicate IDs.
3. Inspect delivery-time target quality.
4. Identify potential data quality problems.

TABLES:
- dbo.train
- dbo.test
- dbo.sample_submission

IMPORTANT:
This stage is READ-ONLY.
No original records will be updated or deleted.
============================================================
*/


/*----------------------------------------------------------
SECTION 1: BASIC DATASET OVERVIEW
Purpose: Verify records and columns in all three tables.
----------------------------------------------------------*/

USE Food_Delivery_Analysis_DB;
GO

SELECT
    'train' AS Table_Name,
    COUNT(*) AS Total_Records,
    (
        SELECT COUNT(*)
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'dbo'
          AND TABLE_NAME = 'train'
    ) AS Total_Columns
FROM dbo.train

UNION ALL

SELECT
    'test',
    COUNT(*),
    (
        SELECT COUNT(*)
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'dbo'
          AND TABLE_NAME = 'test'
    )
FROM dbo.test

UNION ALL

SELECT
    'sample_submission',
    COUNT(*),
    (
        SELECT COUNT(*)
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = 'dbo'
          AND TABLE_NAME = 'sample_submission'
    )
FROM dbo.sample_submission;
GO


/*----------------------------------------------------------
SECTION 2: COLUMN STRUCTURE INSPECTION
Purpose: Review column names and imported data types.
----------------------------------------------------------*/

SELECT
    TABLE_NAME,
    ORDINAL_POSITION,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME IN (
      'train',
      'test',
      'sample_submission'
  )
ORDER BY
    TABLE_NAME,
    ORDINAL_POSITION;
GO


/*----------------------------------------------------------
SECTION 3: MISSING VALUE ASSESSMENT
Purpose:
Identify NULL, blank, NaN, NULL-text and N/A values
across every column of all three tables.

NOTE:
The query dynamically checks every column.
It does not modify the original data.
----------------------------------------------------------*/

DECLARE @TableName SYSNAME;
DECLARE @ValuesList NVARCHAR(MAX);
DECLARE @SQL NVARCHAR(MAX);

DECLARE TableCursor CURSOR LOCAL FAST_FORWARD FOR
SELECT TableName
FROM (
    VALUES
        ('train'),
        ('test'),
        ('sample_submission')
) AS TablesToCheck(TableName);

OPEN TableCursor;

FETCH NEXT FROM TableCursor INTO @TableName;

WHILE @@FETCH_STATUS = 0
BEGIN

    SELECT
        @ValuesList = STRING_AGG(
            CONVERT(
                NVARCHAR(MAX),
                N'(N''' +
                REPLACE(COLUMN_NAME, '''', '''''') +
                N''', CONVERT(NVARCHAR(MAX), t.' +
                QUOTENAME(COLUMN_NAME) +
                N'))'
            ),
            N','
        ) WITHIN GROUP (ORDER BY ORDINAL_POSITION)
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'dbo'
      AND TABLE_NAME = @TableName;

    SET @SQL = N'
    SELECT
        N''' + @TableName + N''' AS Table_Name,
        v.Column_Name,

        COUNT_BIG(*) AS Total_Rows,

        SUM(
            CASE
                WHEN v.Column_Value IS NULL
                  OR LTRIM(RTRIM(v.Column_Value)) = N''''
                  OR UPPER(LTRIM(RTRIM(v.Column_Value)))
                     IN (N''NAN'', N''NULL'', N''N/A'')
                THEN 1
                ELSE 0
            END
        ) AS Missing_Or_Null_Like_Rows,

        SUM(
            CASE
                WHEN v.Column_Value IS NULL
                THEN 1
                ELSE 0
            END
        ) AS Actual_NULL_Rows,

        SUM(
            CASE
                WHEN v.Column_Value IS NOT NULL
                 AND LTRIM(RTRIM(v.Column_Value)) = N''''
                THEN 1
                ELSE 0
            END
        ) AS Blank_Rows,

        SUM(
            CASE
                WHEN UPPER(LTRIM(RTRIM(v.Column_Value)))
                     IN (N''NAN'', N''NULL'', N''N/A'')
                THEN 1
                ELSE 0
            END
        ) AS Text_Missing_Markers

    FROM dbo.' + QUOTENAME(@TableName) + N' AS t

    CROSS APPLY (
        VALUES ' + @ValuesList + N'
    ) AS v(Column_Name, Column_Value)

    GROUP BY v.Column_Name

    ORDER BY Missing_Or_Null_Like_Rows DESC;
    ';

    PRINT 'Missing value assessment for: ' + @TableName;

    EXEC sp_executesql @SQL;

    FETCH NEXT FROM TableCursor INTO @TableName;

END;

CLOSE TableCursor;
DEALLOCATE TableCursor;
GO


/*----------------------------------------------------------
SECTION 4: DUPLICATE ID ASSESSMENT
Purpose:
Check missing IDs and duplicate IDs in all three tables.

NOTE:
Delivery_person_ID is NOT checked for duplicates because
one delivery person can handle multiple orders.
----------------------------------------------------------*/

SELECT
    'train' AS Table_Name,
    COUNT_BIG(*) AS Total_Records,
    COUNT(ID) AS Non_Null_IDs,
    COUNT(DISTINCT ID) AS Distinct_IDs,
    SUM(CASE WHEN ID IS NULL THEN 1 ELSE 0 END)
        AS Missing_IDs,
    COUNT(ID) - COUNT(DISTINCT ID)
        AS Duplicate_ID_Extra_Rows
FROM dbo.train

UNION ALL

SELECT
    'test',
    COUNT_BIG(*),
    COUNT(ID),
    COUNT(DISTINCT ID),
    SUM(CASE WHEN ID IS NULL THEN 1 ELSE 0 END),
    COUNT(ID) - COUNT(DISTINCT ID)
FROM dbo.test

UNION ALL

SELECT
    'sample_submission',
    COUNT_BIG(*),
    COUNT(ID),
    COUNT(DISTINCT ID),
    SUM(CASE WHEN ID IS NULL THEN 1 ELSE 0 END),
    COUNT(ID) - COUNT(DISTINCT ID)
FROM dbo.sample_submission;
GO


/*----------------------------------------------------------
SECTION 4.1: DUPLICATE ID DETAILS
Purpose: Display IDs that appear more than once.
Expected: Ideally, no rows returned.
----------------------------------------------------------*/

SELECT
    'train' AS Table_Name,
    ID,
    COUNT(*) AS Occurrences
FROM dbo.train
GROUP BY ID
HAVING COUNT(*) > 1

UNION ALL

SELECT
    'test',
    ID,
    COUNT(*)
FROM dbo.test
GROUP BY ID
HAVING COUNT(*) > 1

UNION ALL

SELECT
    'sample_submission',
    ID,
    COUNT(*)
FROM dbo.sample_submission
GROUP BY ID
HAVING COUNT(*) > 1;
GO


/*----------------------------------------------------------
SECTION 5: DELIVERY TIME TARGET QUALITY
Purpose:
Inspect the actual delivery-time target in the train table.

Checks:
1. Total target records.
2. Missing target values.
3. Values that cannot be converted into numbers.
4. Minimum, maximum and average delivery time.

The query handles values such as '(min) 24'.
----------------------------------------------------------*/

DECLARE @TargetColumn SYSNAME;
DECLARE @TargetSQL NVARCHAR(MAX);

SELECT TOP 1
    @TargetColumn = COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'train'
  AND COLUMN_NAME LIKE '%Time_taken%';

IF @TargetColumn IS NOT NULL
BEGIN

    SET @TargetSQL = N'
    WITH TargetCheck AS
    (
        SELECT
            CONVERT(NVARCHAR(100), ' +
            QUOTENAME(@TargetColumn) + N') AS Raw_Value,

            TRY_CONVERT(
                DECIMAL(10,2),
                REPLACE(
                    REPLACE(
                        LTRIM(RTRIM(
                            CONVERT(NVARCHAR(100), ' +
                            QUOTENAME(@TargetColumn) + N')
                        )),
                        N''(min)'',
                        N''''
                    ),
                    N'' '',
                    N''''
                )
            ) AS Numeric_Value

        FROM dbo.train
    )

    SELECT
        COUNT(*) AS Total_Records,

        SUM(
            CASE
                WHEN Raw_Value IS NULL
                  OR LTRIM(RTRIM(Raw_Value)) = N''''
                  OR UPPER(LTRIM(RTRIM(Raw_Value)))
                     IN (N''NAN'', N''NULL'', N''N/A'')
                THEN 1
                ELSE 0
            END
        ) AS Missing_Target_Records,

        SUM(
            CASE
                WHEN Raw_Value IS NOT NULL
                 AND LTRIM(RTRIM(Raw_Value)) <> N''''
                 AND UPPER(LTRIM(RTRIM(Raw_Value)))
                     NOT IN (N''NAN'', N''NULL'', N''N/A'')
                 AND Numeric_Value IS NULL
                THEN 1
                ELSE 0
            END
        ) AS Invalid_Numeric_Records,

        MIN(Numeric_Value) AS Minimum_Delivery_Time,

        MAX(Numeric_Value) AS Maximum_Delivery_Time,

        AVG(Numeric_Value) AS Average_Delivery_Time

    FROM TargetCheck;
    ';

    EXEC sp_executesql @TargetSQL;

END
ELSE
BEGIN
    PRINT 'Delivery time target column was not found in dbo.train.';
END;
GO


/*----------------------------------------------------------
SECTION 5.1: RAW TARGET VALUE INSPECTION
Purpose:
Display the most frequent original delivery-time values.
Useful for identifying formatting inconsistencies.
----------------------------------------------------------*/

DECLARE @TargetColumn2 SYSNAME;
DECLARE @TargetSQL2 NVARCHAR(MAX);

SELECT TOP 1
    @TargetColumn2 = COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME = 'train'
  AND COLUMN_NAME LIKE '%Time_taken%';

IF @TargetColumn2 IS NOT NULL
BEGIN

    SET @TargetSQL2 = N'
    SELECT TOP 30
        CONVERT(NVARCHAR(100), ' +
        QUOTENAME(@TargetColumn2) + N') AS Raw_Delivery_Time,
        COUNT(*) AS Frequency

    FROM dbo.train

    GROUP BY ' + QUOTENAME(@TargetColumn2) + N'

    ORDER BY Frequency DESC;
    ';

    EXEC sp_executesql @TargetSQL2;

END;
GO


/*----------------------------------------------------------
END OF STAGE 2

IMPORTANT:
This stage only identifies data quality issues.
No data cleaning has been performed.

Proceed to Stage 3 after reviewing the results.
============================================================
*/


/*
============================================================
PROJECT: FOOD DELIVERY TIME ANALYSIS
DATABASE: Food_Delivery_Analysis_DB
TOOL: Microsoft SQL Server / SSMS

STAGE 3: DATA CLEANING AND TRANSFORMATION

OBJECTIVES:
1. Remove unnecessary spaces.
2. Convert missing-value markers into SQL NULL.
3. Convert text columns into appropriate data types.
4. Standardize delivery-time values.
5. Create separate clean tables.
6. Validate cleaned datasets.

SOURCE TABLES:
- dbo.train
- dbo.test
- dbo.sample_submission

OUTPUT TABLES:
- dbo.train_clean
- dbo.test_clean
- dbo.sample_submission_clean

IMPORTANT:
Original imported tables will remain unchanged.
============================================================
*/


/*----------------------------------------------------------
SECTION 1: SELECT DATABASE
----------------------------------------------------------*/

USE Food_Delivery_Analysis_DB;
GO


/*----------------------------------------------------------
SECTION 2: CREATE CLEAN TRAIN TABLE

Purpose:
- Clean the training dataset.
- Convert numeric, date and time columns.
- Handle missing-value markers.
- Convert delivery time into DECIMAL.

Original table: dbo.train
New table: dbo.train_clean
----------------------------------------------------------*/

IF OBJECT_ID('dbo.train_clean', 'U') IS NOT NULL
    DROP TABLE dbo.train_clean;
GO

SELECT

    /* Customer/order identifier */
    NULLIF(
        LTRIM(RTRIM(ID)),
        ''
    ) AS ID,

    /* Delivery person identifier */
    NULLIF(
        LTRIM(RTRIM(Delivery_person_ID)),
        ''
    ) AS Delivery_person_ID,

    /* Delivery person age */
    TRY_CONVERT(
        INT,
        NULLIF(
            UPPER(LTRIM(RTRIM(Delivery_person_Age))),
            'NAN'
        )
    ) AS Delivery_person_Age,

    /* Delivery person rating */
    TRY_CONVERT(
        DECIMAL(4,2),
        NULLIF(
            UPPER(LTRIM(RTRIM(Delivery_person_Ratings))),
            'NAN'
        )
    ) AS Delivery_person_Ratings,

    /* Restaurant coordinates */
    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(
            UPPER(LTRIM(RTRIM(Restaurant_latitude))),
            'NAN'
        )
    ) AS Restaurant_latitude,

    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(
            UPPER(LTRIM(RTRIM(Restaurant_longitude))),
            'NAN'
        )
    ) AS Restaurant_longitude,

    /* Delivery location coordinates */
    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(
            UPPER(LTRIM(RTRIM(Delivery_location_latitude))),
            'NAN'
        )
    ) AS Delivery_location_latitude,

    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(
            UPPER(LTRIM(RTRIM(Delivery_location_longitude))),
            'NAN'
        )
    ) AS Delivery_location_longitude,

    /* Order date: source format DD-MM-YYYY */
    TRY_CONVERT(
        DATE,
        NULLIF(
            LTRIM(RTRIM(Order_Date)),
            ''
        ),
        105
    ) AS Order_Date,

    /* Order time */
    TRY_CONVERT(
        TIME(0),
        NULLIF(
            LTRIM(RTRIM(Time_Orderd)),
            ''
        )
    ) AS Time_Orderd,

    /* Order pickup time */
    TRY_CONVERT(
        TIME(0),
        NULLIF(
            LTRIM(RTRIM(Time_Order_picked)),
            ''
        )
    ) AS Time_Order_picked,

    /* Weather conditions */
    NULLIF(
        LTRIM(RTRIM(Weatherconditions)),
        ''
    ) AS Weatherconditions,

    /* Traffic density */
    NULLIF(
        LTRIM(RTRIM(Road_traffic_density)),
        ''
    ) AS Road_traffic_density,

    /* Vehicle condition */
    TRY_CONVERT(
        INT,
        NULLIF(
            UPPER(LTRIM(RTRIM(Vehicle_condition))),
            'NAN'
        )
    ) AS Vehicle_condition,

    /* Order type */
    NULLIF(
        LTRIM(RTRIM(Type_of_order)),
        ''
    ) AS Type_of_order,

    /* Vehicle type */
    NULLIF(
        LTRIM(RTRIM(Type_of_vehicle)),
        ''
    ) AS Type_of_vehicle,

    /* Multiple deliveries */
    TRY_CONVERT(
        INT,
        NULLIF(
            UPPER(LTRIM(RTRIM(multiple_deliveries))),
            'NAN'
        )
    ) AS multiple_deliveries,

    /* Festival information */
    NULLIF(
        LTRIM(RTRIM(Festival)),
        ''
    ) AS Festival,

    /* City */
    NULLIF(
        LTRIM(RTRIM(City)),
        ''
    ) AS City,

    /* Delivery time: remove '(min)' and convert to number */
    TRY_CONVERT(
        DECIMAL(10,2),
        NULLIF(
            REPLACE(
                REPLACE(
                    UPPER(LTRIM(RTRIM([Time_taken(min)]))),
                    '(MIN)',
                    ''
                ),
                ' ',
                ''
            ),
            ''
        )
    ) AS Delivery_Time_Minutes

INTO dbo.train_clean
FROM dbo.train;
GO


/*----------------------------------------------------------
SECTION 3: CREATE CLEAN TEST TABLE

Purpose:
Clean the test dataset using the same transformations.

Note:
Test dataset does not contain actual delivery-time target.
----------------------------------------------------------*/

IF OBJECT_ID('dbo.test_clean', 'U') IS NOT NULL
    DROP TABLE dbo.test_clean;
GO

SELECT

    NULLIF(LTRIM(RTRIM(ID)), '') AS ID,

    NULLIF(
        LTRIM(RTRIM(Delivery_person_ID)),
        ''
    ) AS Delivery_person_ID,

    TRY_CONVERT(
        INT,
        NULLIF(UPPER(LTRIM(RTRIM(Delivery_person_Age))), 'NAN')
    ) AS Delivery_person_Age,

    TRY_CONVERT(
        DECIMAL(4,2),
        NULLIF(UPPER(LTRIM(RTRIM(Delivery_person_Ratings))), 'NAN')
    ) AS Delivery_person_Ratings,

    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(UPPER(LTRIM(RTRIM(Restaurant_latitude))), 'NAN')
    ) AS Restaurant_latitude,

    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(UPPER(LTRIM(RTRIM(Restaurant_longitude))), 'NAN')
    ) AS Restaurant_longitude,

    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(UPPER(LTRIM(RTRIM(Delivery_location_latitude))), 'NAN')
    ) AS Delivery_location_latitude,

    TRY_CONVERT(
        DECIMAL(10,6),
        NULLIF(UPPER(LTRIM(RTRIM(Delivery_location_longitude))), 'NAN')
    ) AS Delivery_location_longitude,

    TRY_CONVERT(
        DATE,
        NULLIF(LTRIM(RTRIM(Order_Date)), ''),
        105
    ) AS Order_Date,

    TRY_CONVERT(
        TIME(0),
        NULLIF(LTRIM(RTRIM(Time_Orderd)), '')
    ) AS Time_Orderd,

    TRY_CONVERT(
        TIME(0),
        NULLIF(LTRIM(RTRIM(Time_Order_picked)), '')
    ) AS Time_Order_picked,

    NULLIF(
        LTRIM(RTRIM(Weatherconditions)),
        ''
    ) AS Weatherconditions,

    NULLIF(
        LTRIM(RTRIM(Road_traffic_density)),
        ''
    ) AS Road_traffic_density,

    TRY_CONVERT(
        INT,
        NULLIF(UPPER(LTRIM(RTRIM(Vehicle_condition))), 'NAN')
    ) AS Vehicle_condition,

    NULLIF(
        LTRIM(RTRIM(Type_of_order)),
        ''
    ) AS Type_of_order,

    NULLIF(
        LTRIM(RTRIM(Type_of_vehicle)),
        ''
    ) AS Type_of_vehicle,

    TRY_CONVERT(
        INT,
        NULLIF(UPPER(LTRIM(RTRIM(multiple_deliveries))), 'NAN')
    ) AS multiple_deliveries,

    NULLIF(
        LTRIM(RTRIM(Festival)),
        ''
    ) AS Festival,

    NULLIF(
        LTRIM(RTRIM(City)),
        ''
    ) AS City

INTO dbo.test_clean
FROM dbo.test;
GO


/*----------------------------------------------------------
SECTION 4: CREATE CLEAN SAMPLE SUBMISSION TABLE

Purpose:
Clean the sample submission reference dataset.

IMPORTANT:
Its delivery-time values are sample/reference values,
NOT actual test dataset ground-truth values.
----------------------------------------------------------*/

IF OBJECT_ID('dbo.sample_submission_clean', 'U') IS NOT NULL
    DROP TABLE dbo.sample_submission_clean;
GO

SELECT

    NULLIF(
        LTRIM(RTRIM(ID)),
        ''
    ) AS ID,

    TRY_CONVERT(
        DECIMAL(10,2),
        NULLIF(
            REPLACE(
                REPLACE(
                    UPPER(LTRIM(RTRIM([Time_taken (min)]))),
                    '(MIN)',
                    ''
                ),
                ' ',
                ''
            ),
            ''
        )
    ) AS Sample_Delivery_Time_Minutes

INTO dbo.sample_submission_clean
FROM dbo.sample_submission;
GO


/*----------------------------------------------------------
SECTION 5: TRAIN CLEAN TABLE RECORD VALIDATION

Purpose:
Compare raw and clean record counts.
----------------------------------------------------------*/

SELECT
    'train' AS Table_Name,
    (SELECT COUNT(*) FROM dbo.train) AS Raw_Records,
    (SELECT COUNT(*) FROM dbo.train_clean) AS Clean_Records

UNION ALL

SELECT
    'test',
    (SELECT COUNT(*) FROM dbo.test),
    (SELECT COUNT(*) FROM dbo.test_clean)

UNION ALL

SELECT
    'sample_submission',
    (SELECT COUNT(*) FROM dbo.sample_submission),
    (SELECT COUNT(*) FROM dbo.sample_submission_clean);
GO


/*----------------------------------------------------------
SECTION 6: CLEAN TABLE STRUCTURE

Purpose:
Verify converted data types.
----------------------------------------------------------*/

SELECT
    TABLE_NAME,
    ORDINAL_POSITION,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
  AND TABLE_NAME IN (
      'train_clean',
      'test_clean',
      'sample_submission_clean'
  )
ORDER BY
    TABLE_NAME,
    ORDINAL_POSITION;
GO


/*----------------------------------------------------------
SECTION 7: TRAIN CLEAN DATA PREVIEW

Purpose:
Review the cleaned training records.
----------------------------------------------------------*/

SELECT TOP 10 *
FROM dbo.train_clean;
GO


/*----------------------------------------------------------
SECTION 8: TEST CLEAN DATA PREVIEW

Purpose:
Review the cleaned testing records.
----------------------------------------------------------*/

SELECT TOP 10 *
FROM dbo.test_clean;
GO


/*----------------------------------------------------------
SECTION 9: CLEAN TRAIN MISSING VALUE VALIDATION

Purpose:
Check remaining NULL values in important columns.
----------------------------------------------------------*/

SELECT

    COUNT(*) AS Total_Records,

    SUM(CASE WHEN Delivery_person_Age IS NULL
        THEN 1 ELSE 0 END) AS Missing_Age,

    SUM(CASE WHEN Delivery_person_Ratings IS NULL
        THEN 1 ELSE 0 END) AS Missing_Ratings,

    SUM(CASE WHEN multiple_deliveries IS NULL
        THEN 1 ELSE 0 END) AS Missing_Multiple_Deliveries,

    SUM(CASE WHEN Order_Date IS NULL
        THEN 1 ELSE 0 END) AS Missing_Order_Date,

    SUM(CASE WHEN Time_Orderd IS NULL
        THEN 1 ELSE 0 END) AS Missing_Order_Time,

    SUM(CASE WHEN Delivery_Time_Minutes IS NULL
        THEN 1 ELSE 0 END) AS Missing_Delivery_Time

FROM dbo.train_clean;
GO


/*----------------------------------------------------------
SECTION 10: DELIVERY TIME SUMMARY

Purpose:
Review numeric delivery-time values after conversion.
----------------------------------------------------------*/

SELECT

    COUNT(*) AS Total_Records,

    COUNT(Delivery_Time_Minutes) AS Valid_Delivery_Time_Records,

    MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,

    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time,

    AVG(Delivery_Time_Minutes) AS Average_Delivery_Time

FROM dbo.train_clean;
GO


/*----------------------------------------------------------
END OF STAGE 3

OUTPUT TABLES:
- dbo.train_clean
- dbo.test_clean
- dbo.sample_submission_clean

Original imported tables remain unchanged.

NOTE:
Remaining NULL values will be reviewed before analysis.
No automatic average/zero imputation is performed.
============================================================
*/

/*
============================================================
PROJECT: FOOD DELIVERY TIME ANALYSIS
DATABASE: Food_Delivery_Analysis_DB
TOOL: SQL SERVER MANAGEMENT STUDIO

STAGE 4: EXPLORATORY DATA ANALYSIS (EDA)

OBJECTIVES:
1. Analyze overall delivery performance.
2. Understand delivery time distribution.
3. Analyze traffic and weather impact.
4. Calculate approximate delivery distance.
5. Analyze vehicle condition and multiple deliveries.
6. Compare festival and non-festival orders.
7. Analyze city-wise performance.
8. Analyze delivery person ratings.

SOURCE TABLE:
dbo.train_clean

IMPORTANT:
- Analysis uses actual training delivery-time values.
- Test and sample_submission are not used as ground truth.
- This stage does not modify any existing table.
============================================================
*/


/*----------------------------------------------------------
SECTION 1: OVERALL DELIVERY PERFORMANCE

Purpose:
Calculate important business KPIs.
----------------------------------------------------------*/

USE Food_Delivery_Analysis_DB;
GO

WITH Delivery_Statistics AS
(
    SELECT
        COUNT(*) AS Total_Orders,

        COUNT(Delivery_Time_Minutes)
            AS Valid_Delivery_Records,

        AVG(Delivery_Time_Minutes)
            AS Average_Delivery_Time,

        MIN(Delivery_Time_Minutes)
            AS Minimum_Delivery_Time,

        MAX(Delivery_Time_Minutes)
            AS Maximum_Delivery_Time,

        STDEV(Delivery_Time_Minutes)
            AS Delivery_Time_Std_Dev

    FROM dbo.train_clean
),

Delivery_Median AS
(
    SELECT DISTINCT
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (
            ORDER BY Delivery_Time_Minutes
        )
        OVER () AS Median_Delivery_Time

    FROM dbo.train_clean

    WHERE Delivery_Time_Minutes IS NOT NULL
)

SELECT
    S.Total_Orders,
    S.Valid_Delivery_Records,

    CAST(
        S.Average_Delivery_Time
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    CAST(
        S.Minimum_Delivery_Time
        AS DECIMAL(10,2)
    ) AS Minimum_Delivery_Time,

    CAST(
        S.Maximum_Delivery_Time
        AS DECIMAL(10,2)
    ) AS Maximum_Delivery_Time,

    CAST(
        S.Delivery_Time_Std_Dev
        AS DECIMAL(10,2)
    ) AS Delivery_Time_Std_Dev,

    CAST(
        M.Median_Delivery_Time
        AS DECIMAL(10,2)
    ) AS Median_Delivery_Time

FROM Delivery_Statistics S
CROSS JOIN Delivery_Median M;
GO


/*----------------------------------------------------------
SECTION 2: DELIVERY TIME DISTRIBUTION

Purpose:
Group orders according to delivery time.
----------------------------------------------------------*/

SELECT
    CASE
        WHEN Delivery_Time_Minutes < 20
            THEN 'Under 20 Minutes'

        WHEN Delivery_Time_Minutes < 30
            THEN '20-29 Minutes'

        WHEN Delivery_Time_Minutes < 40
            THEN '30-39 Minutes'

        WHEN Delivery_Time_Minutes < 50
            THEN '40-49 Minutes'

        ELSE '50 Minutes and Above'
    END AS Delivery_Time_Category,

    COUNT(*) AS Total_Orders,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS Order_Percentage

FROM dbo.train_clean
WHERE Delivery_Time_Minutes IS NOT NULL

GROUP BY
    CASE
        WHEN Delivery_Time_Minutes < 20
            THEN 'Under 20 Minutes'
        WHEN Delivery_Time_Minutes < 30
            THEN '20-29 Minutes'
        WHEN Delivery_Time_Minutes < 40
            THEN '30-39 Minutes'
        WHEN Delivery_Time_Minutes < 50
            THEN '40-49 Minutes'
        ELSE '50 Minutes and Above'
    END

ORDER BY
    MIN(Delivery_Time_Minutes);
GO


/*----------------------------------------------------------
SECTION 3: TRAFFIC IMPACT ANALYSIS

Purpose:
Compare average delivery time across traffic levels.
----------------------------------------------------------*/

SELECT
    Road_traffic_density,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    MIN(Delivery_Time_Minutes)
        AS Minimum_Delivery_Time,

    MAX(Delivery_Time_Minutes)
        AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND Road_traffic_density IS NOT NULL

GROUP BY Road_traffic_density

ORDER BY Average_Delivery_Time DESC;
GO


/*----------------------------------------------------------
SECTION 4: WEATHER IMPACT ANALYSIS

Purpose:
Compare delivery time under different weather conditions.
----------------------------------------------------------*/

SELECT
    Weatherconditions,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    CAST(
        MIN(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Minimum_Delivery_Time,

    CAST(
        MAX(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND Weatherconditions IS NOT NULL

GROUP BY Weatherconditions

ORDER BY Average_Delivery_Time DESC;
GO


/*----------------------------------------------------------
SECTION 5: DISTANCE ANALYSIS

Purpose:
Calculate approximate straight-line distance between
restaurant and delivery location using Haversine formula.

Distance unit: Kilometers.

NOTE:
This is geographical straight-line distance,
not actual road travel distance.
----------------------------------------------------------*/

WITH Distance_Calculation AS
(
    SELECT

        ID,

        Delivery_Time_Minutes,

        6371.0 * 2.0 * ASIN(
            SQRT(
                CASE
                    WHEN
                        (
                            POWER(
                                SIN(
                                    (
                                        RADIANS(
                                            Delivery_location_latitude -
                                            Restaurant_latitude
                                        )
                                    ) / 2.0
                                ),
                                2
                            )
                            +
                            COS(RADIANS(Restaurant_latitude))
                            *
                            COS(RADIANS(Delivery_location_latitude))
                            *
                            POWER(
                                SIN(
                                    (
                                        RADIANS(
                                            Delivery_location_longitude -
                                            Restaurant_longitude
                                        )
                                    ) / 2.0
                                ),
                                2
                            )
                        ) > 1
                    THEN 1.0

                    ELSE
                        (
                            POWER(
                                SIN(
                                    (
                                        RADIANS(
                                            Delivery_location_latitude -
                                            Restaurant_latitude
                                        )
                                    ) / 2.0
                                ),
                                2
                            )
                            +
                            COS(RADIANS(Restaurant_latitude))
                            *
                            COS(RADIANS(Delivery_location_latitude))
                            *
                            POWER(
                                SIN(
                                    (
                                        RADIANS(
                                            Delivery_location_longitude -
                                            Restaurant_longitude
                                        )
                                    ) / 2.0
                                ),
                                2
                            )
                        )
                END
            )
        ) AS Distance_KM

    FROM dbo.train_clean

    WHERE Restaurant_latitude IS NOT NULL
      AND Restaurant_longitude IS NOT NULL
      AND Delivery_location_latitude IS NOT NULL
      AND Delivery_location_longitude IS NOT NULL
      AND Delivery_Time_Minutes IS NOT NULL
),

Distance_Buckets AS
(
    SELECT
        ID,
        Delivery_Time_Minutes,
        Distance_KM,

        CASE
            WHEN Distance_KM < 2 THEN '0-2 KM'
            WHEN Distance_KM < 5 THEN '2-5 KM'
            WHEN Distance_KM < 10 THEN '5-10 KM'
            ELSE '10 KM and Above'
        END AS Distance_Category

    FROM Distance_Calculation
)

SELECT
    Distance_Category,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Distance_KM)
        AS DECIMAL(10,2)
    ) AS Average_Distance_KM,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time

FROM Distance_Buckets

GROUP BY Distance_Category

ORDER BY MIN(Distance_KM);
GO


/*----------------------------------------------------------
SECTION 6: VEHICLE CONDITION ANALYSIS

Purpose:
Compare delivery time across vehicle condition levels.
----------------------------------------------------------*/

SELECT
    Vehicle_condition,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND Vehicle_condition IS NOT NULL

GROUP BY Vehicle_condition

ORDER BY Vehicle_condition;
GO


/*----------------------------------------------------------
SECTION 7: MULTIPLE DELIVERIES ANALYSIS

Purpose:
Analyze delivery time based on number of deliveries
handled together.
----------------------------------------------------------*/

SELECT
    multiple_deliveries,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    CAST(
        MAX(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND multiple_deliveries IS NOT NULL

GROUP BY multiple_deliveries

ORDER BY multiple_deliveries;
GO


/*----------------------------------------------------------
SECTION 8: FESTIVAL IMPACT ANALYSIS

Purpose:
Compare delivery time during festival and non-festival
orders.
----------------------------------------------------------*/

SELECT
    Festival,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    MIN(Delivery_Time_Minutes)
        AS Minimum_Delivery_Time,

    MAX(Delivery_Time_Minutes)
        AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND Festival IS NOT NULL

GROUP BY Festival

ORDER BY Average_Delivery_Time DESC;
GO


/*----------------------------------------------------------
SECTION 9: CITY-WISE DELIVERY PERFORMANCE

Purpose:
Compare average delivery time across cities.
----------------------------------------------------------*/

SELECT
    City,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    CAST(
        STDEV(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Delivery_Time_Std_Dev,

    MIN(Delivery_Time_Minutes)
        AS Minimum_Delivery_Time,

    MAX(Delivery_Time_Minutes)
        AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND City IS NOT NULL

GROUP BY City

ORDER BY Average_Delivery_Time DESC;
GO


/*----------------------------------------------------------
SECTION 10: DELIVERY PERSON RATINGS ANALYSIS

Purpose:
Compare delivery time across delivery person ratings.
----------------------------------------------------------*/

SELECT
    Delivery_person_Ratings,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    CAST(
        MIN(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Minimum_Delivery_Time,

    CAST(
        MAX(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND Delivery_person_Ratings IS NOT NULL

GROUP BY Delivery_person_Ratings

ORDER BY Delivery_person_Ratings DESC;
GO


/*----------------------------------------------------------
END OF STAGE 4

OUTPUT:
1. Overall delivery KPIs.
2. Delivery time distribution.
3. Traffic analysis.
4. Weather analysis.
5. Distance analysis.
6. Vehicle condition analysis.
7. Multiple deliveries analysis.
8. Festival analysis.
9. City-wise analysis.
10. Delivery person rating analysis.

All results are based on the cleaned training dataset.
============================================================
*/


/*
============================================================
PROJECT: FOOD DELIVERY TIME ANALYSIS
DATABASE: Food_Delivery_Analysis_DB
STAGE 5: ADVANCED SQL ANALYSIS
============================================================

OBJECTIVES:
1. Analyze daily delivery trends and moving averages.
2. Rank cities based on delivery performance.
3. Rank delivery persons based on observed delivery time.
4. Analyze combined traffic and weather conditions.
5. Divide deliveries into four time quartiles.
6. Identify orders taking longer than average.
7. Calculate city-wise delivery time contribution.
8. Rank vehicle condition groups.

SOURCE TABLE: dbo.train_clean

IMPORTANT:
This is descriptive analysis using the training dataset.
The results show observed patterns, not proven causation.
============================================================
*/

USE Food_Delivery_Analysis_DB;
GO

/*
============================================================
SECTION 1: DAILY DELIVERY TREND
TECHNIQUE: CTE + WINDOW FUNCTION
============================================================

Business Question:
How does average delivery time change over time?

Analysis:
- Daily order count
- Daily average delivery time
- Seven-day moving average

NOTE:
The moving average uses the current date and previous
six available dates in the dataset.
*/

WITH Daily_Delivery AS
(
    SELECT
        Order_Date,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Order_Date IS NOT NULL
    GROUP BY Order_Date
)
SELECT
    Order_Date,
    Total_Orders,

    CAST(
        Average_Delivery_Time AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    CAST(
        AVG(Average_Delivery_Time) OVER
        (
            ORDER BY Order_Date
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        )
        AS DECIMAL(10,2)
    ) AS Moving_Average_7_Days

FROM Daily_Delivery
ORDER BY Order_Date;
GO


/*
============================================================
SECTION 2: CITY PERFORMANCE RANKING
TECHNIQUE: CTE + RANK + DENSE_RANK
============================================================

Business Question:
Which cities have faster and slower average delivery times?

Analysis:
- Total orders per city
- Average delivery time
- Fastest city ranking
- Slowest city ranking

Lower average delivery time = faster observed delivery.
*/

WITH City_Performance AS
(
    SELECT
        City,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND City IS NOT NULL
    GROUP BY City
)
SELECT
    City,
    Total_Orders,

    CAST(
        Average_Delivery_Time AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    RANK() OVER
    (
        ORDER BY Average_Delivery_Time ASC
    ) AS Fastest_City_Rank,

    DENSE_RANK() OVER
    (
        ORDER BY Average_Delivery_Time DESC
    ) AS Slowest_City_Rank

FROM City_Performance
ORDER BY Average_Delivery_Time ASC;
GO


/*
============================================================
SECTION 3: DELIVERY PERSON PERFORMANCE
TECHNIQUE: CTE + HAVING + RANK
============================================================

Business Question:
Which delivery persons have lower average delivery times?

Analysis:
- Total deliveries per delivery person
- Average delivery time
- Performance ranking

FILTER:
Only delivery persons with at least 20 valid deliveries.

CAUTION:
This is not a complete employee performance score.
Route difficulty, workload and other factors are not adjusted.
*/

WITH Delivery_Person_Performance AS
(
    SELECT
        Delivery_person_ID,
        COUNT(*) AS Total_Deliveries,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Delivery_person_ID IS NOT NULL
    GROUP BY Delivery_person_ID
    HAVING COUNT(*) >= 20
)
SELECT
    Delivery_person_ID,
    Total_Deliveries,

    CAST(
        Average_Delivery_Time AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    RANK() OVER
    (
        ORDER BY Average_Delivery_Time ASC
    ) AS Performance_Rank

FROM Delivery_Person_Performance
ORDER BY Performance_Rank;
GO


/*
============================================================
SECTION 4: TRAFFIC AND WEATHER COMBINED ANALYSIS
TECHNIQUE: MULTIPLE COLUMN GROUPING + AGGREGATION
============================================================

Business Question:
How do traffic and weather combinations relate to
average delivery time?

Analysis:
- Traffic density
- Weather conditions
- Total orders
- Average delivery time
- Maximum delivery time
*/

SELECT
    Road_traffic_density,
    Weatherconditions,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes) AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

FROM dbo.train_clean
WHERE Delivery_Time_Minutes IS NOT NULL
  AND Road_traffic_density IS NOT NULL
  AND Weatherconditions IS NOT NULL

GROUP BY
    Road_traffic_density,
    Weatherconditions

ORDER BY Average_Delivery_Time DESC;
GO


/*
============================================================
SECTION 5: DELIVERY TIME QUARTILE ANALYSIS
TECHNIQUE: NTILE WINDOW FUNCTION
============================================================

Business Question:
How are orders distributed across delivery-time groups?

Analysis:
NTILE(4) divides valid delivery records into four
approximately equal-sized groups based on delivery time.

Quartile 1 = Fastest group
Quartile 4 = Slowest group
*/

WITH Delivery_Quartiles AS
(
    SELECT
        ID,
        Delivery_Time_Minutes,

        NTILE(4) OVER
        (
            ORDER BY Delivery_Time_Minutes, ID
        ) AS Delivery_Time_Quartile

    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
)
SELECT
    Delivery_Time_Quartile,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes) AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,

    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

FROM Delivery_Quartiles
GROUP BY Delivery_Time_Quartile
ORDER BY Delivery_Time_Quartile;
GO


/*
============================================================
SECTION 6: ABOVE-AVERAGE DELIVERY TIME ORDERS
TECHNIQUE: CTE + CROSS JOIN
============================================================

Business Question:
Which orders took longer than the overall average
delivery time?

Analysis:
- Order ID
- City
- Traffic density
- Weather conditions
- Multiple deliveries
- Actual delivery time
*/

WITH Overall_Average AS
(
    SELECT
        AVG(Delivery_Time_Minutes) AS Average_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
)
SELECT
    T.ID,
    T.City,
    T.Road_traffic_density,
    T.Weatherconditions,
    T.multiple_deliveries,
    T.Delivery_Time_Minutes,

    CAST(
        A.Average_Time AS DECIMAL(10,2)
    ) AS Overall_Average_Time

FROM dbo.train_clean AS T
CROSS JOIN Overall_Average AS A

WHERE T.Delivery_Time_Minutes > A.Average_Time

ORDER BY T.Delivery_Time_Minutes DESC;
GO


/*
============================================================
SECTION 7: CITY-WISE DELIVERY TIME CONTRIBUTION
TECHNIQUE: CTE + WINDOW AGGREGATION
============================================================

Business Question:
What percentage of total delivery minutes comes from
each city?

Analysis:
- Total orders per city
- Total delivery minutes per city
- Percentage contribution to all city delivery minutes

NOTE:
This measures contribution to total delivery minutes,
not the percentage of delayed orders.
*/

WITH City_Delivery AS
(
    SELECT
        City,
        COUNT(*) AS Total_Orders,

        SUM(Delivery_Time_Minutes) AS Total_Delivery_Time

    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND City IS NOT NULL

    GROUP BY City
)
SELECT
    City,
    Total_Orders,
    Total_Delivery_Time,

    CAST(
        100.0 * Total_Delivery_Time /
        NULLIF(
            SUM(Total_Delivery_Time) OVER (),
            0
        )
        AS DECIMAL(10,2)
    ) AS Delivery_Time_Contribution_Percentage

FROM City_Delivery
ORDER BY Delivery_Time_Contribution_Percentage DESC;
GO


/*
============================================================
SECTION 8: VEHICLE CONDITION PERFORMANCE RANKING
TECHNIQUE: CTE + DENSE_RANK
============================================================

Business Question:
How does vehicle condition relate to average
delivery time?

Analysis:
- Vehicle condition
- Number of orders
- Average delivery time
- Delivery speed ranking
*/

WITH Vehicle_Performance AS
(
    SELECT
        Vehicle_condition,
        COUNT(*) AS Total_Orders,

        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time

    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Vehicle_condition IS NOT NULL

    GROUP BY Vehicle_condition
)
SELECT
    Vehicle_condition,
    Total_Orders,

    CAST(
        Average_Delivery_Time AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    DENSE_RANK() OVER
    (
        ORDER BY Average_Delivery_Time ASC
    ) AS Delivery_Speed_Rank

FROM Vehicle_Performance
ORDER BY Delivery_Speed_Rank;
GO


/*
============================================================
STAGE 5: FINAL VALIDATION
============================================================

Check:
- Number of valid delivery records
- Number of distinct cities
- Number of delivery persons
- Overall average delivery time

This is a read-only validation query.
*/

SELECT
    COUNT(*) AS Total_Records,

    COUNT(Delivery_Time_Minutes) AS Valid_Delivery_Records,

    COUNT(DISTINCT City) AS Total_Cities,

    COUNT(DISTINCT Delivery_person_ID) AS Total_Delivery_Persons,

    CAST(
        AVG(Delivery_Time_Minutes) AS DECIMAL(10,2)
    ) AS Overall_Average_Delivery_Time

FROM dbo.train_clean;
GO

/*
============================================================
END OF STAGE 5
FOOD DELIVERY TIME ANALYSIS
============================================================
*/


/*
============================================================
PROJECT: FOOD DELIVERY TIME ANALYSIS
DATABASE: Food_Delivery_Analysis_DB
STAGE 6: BUSINESS INSIGHTS AND RECOMMENDATIONS
============================================================

OBJECTIVE:
Analyze delivery operations and identify business areas
that may require improvement.

BUSINESS QUESTIONS:
1. What is the overall delivery performance?
2. Which traffic conditions are associated with delays?
3. Which weather conditions have higher delivery times?
4. How does delivery distance relate to delivery time?
5. How do multiple deliveries relate to delivery time?
6. Which cities have higher average delivery times?
7. How do delivery ratings relate to delivery time?
8. Which traffic-weather segments deserve priority attention?

SOURCE:
dbo.train_clean

NOTE:
This is observational analysis. Results do not establish
causation or prove that a particular factor caused delays.
============================================================
*/

USE Food_Delivery_Analysis_DB;
GO


/*
============================================================
SECTION 1: OVERALL BUSINESS PERFORMANCE
============================================================

Business Question:
What is the overall delivery performance?

KPIs:
- Total orders
- Valid delivery records
- Average delivery time
- Median delivery time
- Maximum delivery time
- Standard deviation
*/

WITH Overall_Statistics AS
(
    SELECT
        COUNT(*) AS Total_Orders,
        COUNT(Delivery_Time_Minutes) AS Valid_Deliveries,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time,
        MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,
        MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time,
        STDEV(Delivery_Time_Minutes) AS Delivery_Time_Std_Dev
    FROM dbo.train_clean
),
Median_Statistics AS
(
    SELECT DISTINCT
        PERCENTILE_CONT(0.5)
        WITHIN GROUP
        (
            ORDER BY Delivery_Time_Minutes
        )
        OVER () AS Median_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
)
SELECT
    O.Total_Orders,
    O.Valid_Deliveries,

    CAST(O.Average_Delivery_Time AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    CAST(M.Median_Delivery_Time AS DECIMAL(10,2))
        AS Median_Delivery_Time,

    O.Minimum_Delivery_Time,
    O.Maximum_Delivery_Time,

    CAST(O.Delivery_Time_Std_Dev AS DECIMAL(10,2))
        AS Delivery_Time_Std_Dev

FROM Overall_Statistics O
CROSS JOIN Median_Statistics M;
GO


/*
============================================================
SECTION 2: TRAFFIC-RELATED BUSINESS INSIGHTS
============================================================

Business Question:
Which traffic conditions are associated with longer
delivery times?

Analysis:
- Order count
- Average delivery time
- Difference from overall average
- Percentage difference from overall average
*/

WITH Overall_Average AS
(
    SELECT
        AVG(Delivery_Time_Minutes) AS Average_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
),
Traffic_Analysis AS
(
    SELECT
        Road_traffic_density,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Road_traffic_density IS NOT NULL
    GROUP BY Road_traffic_density
)
SELECT
    T.Road_traffic_density,
    T.Total_Orders,

    CAST(T.Average_Delivery_Time AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    CAST(A.Average_Time AS DECIMAL(10,2))
        AS Overall_Average,

    CAST(
        T.Average_Delivery_Time - A.Average_Time
        AS DECIMAL(10,2)
    ) AS Difference_From_Overall,

    CAST(
        100.0 * (T.Average_Delivery_Time - A.Average_Time)
        / NULLIF(A.Average_Time, 0)
        AS DECIMAL(10,2)
    ) AS Percentage_Difference

FROM Traffic_Analysis T
CROSS JOIN Overall_Average A
ORDER BY T.Average_Delivery_Time DESC;
GO


/*
============================================================
SECTION 3: WEATHER-RELATED BUSINESS INSIGHTS
============================================================

Business Question:
Which weather conditions have higher average
delivery times?

Analysis:
- Weather condition
- Total orders
- Average delivery time
- Difference from overall average
*/

WITH Overall_Average AS
(
    SELECT
        AVG(Delivery_Time_Minutes) AS Average_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
),
Weather_Analysis AS
(
    SELECT
        Weatherconditions,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Weatherconditions IS NOT NULL
    GROUP BY Weatherconditions
)
SELECT
    W.Weatherconditions,
    W.Total_Orders,

    CAST(W.Average_Delivery_Time AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    CAST(A.Average_Time AS DECIMAL(10,2))
        AS Overall_Average,

    CAST(
        W.Average_Delivery_Time - A.Average_Time
        AS DECIMAL(10,2)
    ) AS Difference_From_Overall

FROM Weather_Analysis W
CROSS JOIN Overall_Average A
ORDER BY W.Average_Delivery_Time DESC;
GO


/*
============================================================
SECTION 4: DELIVERY DISTANCE BUSINESS INSIGHTS
============================================================

Business Question:
How does straight-line delivery distance relate to
average delivery time?

Method:
Haversine formula using restaurant and delivery
location coordinates.

DISTANCE LIMITATIONS:
This calculates straight-line distance, not actual
road distance.
*/

WITH Distance_Calculation AS
(
    SELECT
        ID,
        Delivery_Time_Minutes,

        6371.0 * 2 * ASIN
        (
            SQRT
            (
                CASE
                    WHEN H.Distance_Value > 1 THEN 1.0
                    WHEN H.Distance_Value < 0 THEN 0.0
                    ELSE H.Distance_Value
                END
            )
        ) AS Distance_KM

    FROM dbo.train_clean

    CROSS APPLY
    (
        SELECT
            POWER(
                SIN(
                    RADIANS(
                        Delivery_location_latitude -
                        Restaurant_latitude
                    ) / 2
                ), 2
            )
            +
            COS(RADIANS(Restaurant_latitude))
            *
            COS(RADIANS(Delivery_location_latitude))
            *
            POWER(
                SIN(
                    RADIANS(
                        Delivery_location_longitude -
                        Restaurant_longitude
                    ) / 2
                ), 2
            ) AS Distance_Value
    ) H

    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Restaurant_latitude IS NOT NULL
      AND Restaurant_longitude IS NOT NULL
      AND Delivery_location_latitude IS NOT NULL
      AND Delivery_location_longitude IS NOT NULL

      AND Restaurant_latitude BETWEEN -90 AND 90
      AND Delivery_location_latitude BETWEEN -90 AND 90
      AND Restaurant_longitude BETWEEN -180 AND 180
      AND Delivery_location_longitude BETWEEN -180 AND 180
),
Distance_Groups AS
(
    SELECT
        CASE
            WHEN Distance_KM < 2 THEN '0-2 KM'
            WHEN Distance_KM < 5 THEN '2-5 KM'
            WHEN Distance_KM < 10 THEN '5-10 KM'
            ELSE '10+ KM'
        END AS Distance_Category,

        Distance_KM,
        Delivery_Time_Minutes

    FROM Distance_Calculation
)
SELECT
    Distance_Category,
    COUNT(*) AS Total_Orders,

    CAST(AVG(Distance_KM) AS DECIMAL(10,2))
        AS Average_Distance_KM,

    CAST(AVG(Delivery_Time_Minutes) AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,
    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

FROM Distance_Groups
GROUP BY Distance_Category
ORDER BY
    CASE Distance_Category
        WHEN '0-2 KM' THEN 1
        WHEN '2-5 KM' THEN 2
        WHEN '5-10 KM' THEN 3
        ELSE 4
    END;
GO


/*
============================================================
SECTION 5: MULTIPLE DELIVERIES BUSINESS INSIGHTS
============================================================

Business Question:
How does the number of multiple deliveries relate to
average delivery time?

Analysis:
- Multiple deliveries
- Total orders
- Average delivery time
- Difference from overall average
*/

WITH Overall_Average AS
(
    SELECT
        AVG(Delivery_Time_Minutes) AS Average_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
),
Multiple_Delivery_Analysis AS
(
    SELECT
        multiple_deliveries,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND multiple_deliveries IS NOT NULL
    GROUP BY multiple_deliveries
)
SELECT
    M.multiple_deliveries,
    M.Total_Orders,

    CAST(M.Average_Delivery_Time AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    CAST(A.Average_Time AS DECIMAL(10,2))
        AS Overall_Average,

    CAST(
        M.Average_Delivery_Time - A.Average_Time
        AS DECIMAL(10,2)
    ) AS Difference_From_Overall

FROM Multiple_Delivery_Analysis M
CROSS JOIN Overall_Average A
ORDER BY M.multiple_deliveries;
GO


/*
============================================================
SECTION 6: CITY-WISE BUSINESS PERFORMANCE
============================================================

Business Question:
Which cities may require more operational attention?

Analysis:
- Total orders
- Average delivery time
- Median delivery time
- Difference from overall average
- City ranking

A city with higher average delivery time can be
investigated further.
*/

WITH Overall_Average AS
(
    SELECT
        AVG(Delivery_Time_Minutes) AS Average_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
),
City_Statistics AS
(
    SELECT
        City,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time,

        PERCENTILE_CONT(0.5)
        WITHIN GROUP
        (
            ORDER BY Delivery_Time_Minutes
        )
        OVER
        (
            PARTITION BY City
        ) AS Median_Delivery_Time

    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND City IS NOT NULL
)
SELECT DISTINCT
    C.City,
    C.Total_Orders,

    CAST(C.Average_Delivery_Time AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    CAST(C.Median_Delivery_Time AS DECIMAL(10,2))
        AS Median_Delivery_Time,

    CAST(A.Average_Time AS DECIMAL(10,2))
        AS Overall_Average,

    CAST(
        C.Average_Delivery_Time - A.Average_Time
        AS DECIMAL(10,2)
    ) AS Difference_From_Overall,

    RANK() OVER
    (
        ORDER BY C.Average_Delivery_Time DESC
    ) AS Highest_Delivery_Time_Rank

FROM City_Statistics C
CROSS JOIN Overall_Average A
ORDER BY C.Average_Delivery_Time DESC;
GO


/*
============================================================
SECTION 7: DELIVERY RATINGS BUSINESS INSIGHTS
============================================================

Business Question:
How do delivery person ratings relate to delivery time?

Analysis:
- Delivery person rating
- Total orders
- Average delivery time
- Minimum and maximum delivery time

NOTE:
This is an observed relationship, not proof that
ratings cause faster or slower delivery.
*/

WITH Rating_Analysis AS
(
    SELECT
        Delivery_person_Ratings,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Delivery_person_Ratings IS NOT NULL
    GROUP BY Delivery_person_Ratings
)
SELECT
    Delivery_person_Ratings,
    Total_Orders,

    CAST(Average_Delivery_Time AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,
    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

FROM Rating_Analysis
JOIN dbo.train_clean
    ON Rating_Analysis.Delivery_person_Ratings =
       dbo.train_clean.Delivery_person_Ratings

GROUP BY
    Rating_Analysis.Delivery_person_Ratings,
    Rating_Analysis.Total_Orders,
    Rating_Analysis.Average_Delivery_Time

ORDER BY Delivery_person_Ratings DESC;
GO


/*
============================================================
SECTION 8: HIGH-PRIORITY TRAFFIC AND WEATHER SEGMENTS
============================================================

Business Question:
Which traffic-weather combinations should be
investigated first?

PRIORITY RULE:
- At least 100 orders in the segment.
- Average delivery time greater than overall average.

This is an analytical prioritization rule, not an
official company SLA or operational standard.
*/

WITH Overall_Average AS
(
    SELECT
        AVG(Delivery_Time_Minutes) AS Average_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
),
Segment_Analysis AS
(
    SELECT
        Road_traffic_density,
        Weatherconditions,
        COUNT(*) AS Total_Orders,
        AVG(Delivery_Time_Minutes) AS Average_Delivery_Time
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL
      AND Road_traffic_density IS NOT NULL
      AND Weatherconditions IS NOT NULL
    GROUP BY
        Road_traffic_density,
        Weatherconditions
)
SELECT
    S.Road_traffic_density,
    S.Weatherconditions,
    S.Total_Orders,

    CAST(S.Average_Delivery_Time AS DECIMAL(10,2))
        AS Average_Delivery_Time,

    CAST(A.Average_Time AS DECIMAL(10,2))
        AS Overall_Average,

    CAST(
        S.Average_Delivery_Time - A.Average_Time
        AS DECIMAL(10,2)
    ) AS Difference_From_Overall,

    CASE
        WHEN S.Total_Orders >= 100
         AND S.Average_Delivery_Time > A.Average_Time
            THEN 'High Priority'

        WHEN S.Average_Delivery_Time > A.Average_Time
            THEN 'Monitor'

        ELSE 'Normal'
    END AS Business_Priority

FROM Segment_Analysis S
CROSS JOIN Overall_Average A
ORDER BY
    CASE
        WHEN S.Total_Orders >= 100
         AND S.Average_Delivery_Time > A.Average_Time
            THEN 1
        WHEN S.Average_Delivery_Time > A.Average_Time
            THEN 2
        ELSE 3
    END,
    S.Average_Delivery_Time DESC;
GO


/*
============================================================
FINAL VALIDATION
============================================================

Check the number of records used for business analysis.
*/

SELECT
    COUNT(*) AS Total_Records,
    COUNT(Delivery_Time_Minutes) AS Valid_Delivery_Records,
    COUNT(DISTINCT City) AS Total_Cities,
    COUNT(DISTINCT Road_traffic_density) AS Traffic_Categories,
    COUNT(DISTINCT Weatherconditions) AS Weather_Categories,

    CAST(
        AVG(Delivery_Time_Minutes) AS DECIMAL(10,2)
    ) AS Overall_Average_Delivery_Time

FROM dbo.train_clean;
GO

/*
============================================================
END OF STAGE 6
BUSINESS INSIGHTS AND RECOMMENDATIONS
============================================================
*/

/*
============================================================
PROJECT: FOOD DELIVERY TIME ANALYSIS
DATABASE: Food_Delivery_Analysis_DB
STAGE 7: VIEWS, STORED PROCEDURES AND INDEXING
============================================================

OBJECTIVES:
1. Create reusable SQL Views.
2. Create and execute Stored Procedures.
3. Create Nonclustered Indexes.
4. Validate database objects.
5. Analyze query execution plans.

SOURCE TABLE:
dbo.train_clean

IMPORTANT:
This stage creates database objects and indexes.
It does not modify the original dataset records.
============================================================
*/

USE Food_Delivery_Analysis_DB;
GO


/*
============================================================
SECTION 1: CREATE SQL VIEWS
============================================================

VIEW 1:
v_Daily_Delivery_Summary

Purpose:
Provides daily order count and average delivery time.
*/

CREATE OR ALTER VIEW dbo.v_Daily_Delivery_Summary
AS
SELECT
    Order_Date,
    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,
    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND Order_Date IS NOT NULL

GROUP BY Order_Date;
GO


/*
VIEW 2:
v_City_Delivery_Performance

Purpose:
Provides city-wise delivery performance metrics.
*/

CREATE OR ALTER VIEW dbo.v_City_Delivery_Performance
AS
SELECT
    City,
    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,
    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND City IS NOT NULL

GROUP BY City;
GO


/*
VIEW 3:
v_Traffic_Weather_Summary

Purpose:
Provides delivery performance by traffic and weather.
*/

CREATE OR ALTER VIEW dbo.v_Traffic_Weather_Summary
AS
SELECT
    Road_traffic_density,
    Weatherconditions,

    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time,

    MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

FROM dbo.train_clean

WHERE Delivery_Time_Minutes IS NOT NULL
  AND Road_traffic_density IS NOT NULL
  AND Weatherconditions IS NOT NULL

GROUP BY
    Road_traffic_density,
    Weatherconditions;
GO


/*
============================================================
SECTION 1.1: TEST ALL CREATED VIEWS
============================================================
*/

-- Test View 1: Daily Delivery Summary
SELECT *
FROM dbo.v_Daily_Delivery_Summary
ORDER BY Order_Date;
GO

-- Test View 2: City Delivery Performance
SELECT *
FROM dbo.v_City_Delivery_Performance
ORDER BY Average_Delivery_Time DESC;
GO

-- Test View 3: Traffic and Weather Summary
SELECT *
FROM dbo.v_Traffic_Weather_Summary
ORDER BY Average_Delivery_Time DESC;
GO


/*
============================================================
SECTION 2: CREATE STORED PROCEDURES
============================================================

PROCEDURE 1:
usp_Get_City_Delivery_Performance

Purpose:
Returns delivery performance for all cities or
one selected city.

Parameter:
@City = Optional city name.
*/


CREATE OR ALTER PROCEDURE dbo.usp_Get_City_Delivery_Performance
    @City NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        City,
        COUNT(*) AS Total_Orders,

        CAST(
            AVG(Delivery_Time_Minutes)
            AS DECIMAL(10,2)
        ) AS Average_Delivery_Time,

        MIN(Delivery_Time_Minutes) AS Minimum_Delivery_Time,
        MAX(Delivery_Time_Minutes) AS Maximum_Delivery_Time

    FROM dbo.train_clean

    WHERE Delivery_Time_Minutes IS NOT NULL
      AND City IS NOT NULL
      AND (@City IS NULL OR City = @City)

    GROUP BY City
    ORDER BY Average_Delivery_Time DESC;
END;
GO


/*
PROCEDURE 2:
usp_Get_High_Delivery_Time_Orders

Purpose:
Returns orders taking longer than the overall
average delivery time.

No manual average calculation is required.
*/


CREATE OR ALTER PROCEDURE dbo.usp_Get_High_Delivery_Time_Orders
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OverallAverage DECIMAL(10,2);

    SELECT
        @OverallAverage = AVG(Delivery_Time_Minutes)
    FROM dbo.train_clean
    WHERE Delivery_Time_Minutes IS NOT NULL;

    SELECT
        ID,
        City,
        Road_traffic_density,
        Weatherconditions,
        multiple_deliveries,
        Delivery_Time_Minutes,

        @OverallAverage AS Overall_Average_Delivery_Time

    FROM dbo.train_clean

    WHERE Delivery_Time_Minutes > @OverallAverage

    ORDER BY Delivery_Time_Minutes DESC;
END;
GO


/*
============================================================
SECTION 2.1: EXECUTE STORED PROCEDURES
============================================================
*/

-- Execute Procedure 1: All Cities
EXEC dbo.usp_Get_City_Delivery_Performance;
GO

-- Execute Procedure 2: High Delivery Time Orders
EXEC dbo.usp_Get_High_Delivery_Time_Orders;
GO


/*
============================================================
SECTION 3: CREATE NONCLUSTERED INDEXES
============================================================

Index 1:
IX_train_clean_Order_Date

Purpose:
Supports queries filtering or sorting by order date.
*/

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_train_clean_Order_Date'
      AND object_id = OBJECT_ID('dbo.train_clean')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_train_clean_Order_Date
    ON dbo.train_clean (Order_Date)
    INCLUDE (Delivery_Time_Minutes, ID);
END;
GO


/*
Index 2:
IX_train_clean_City

Purpose:
Supports city-based delivery performance analysis.
*/

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_train_clean_City'
      AND object_id = OBJECT_ID('dbo.train_clean')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_train_clean_City
    ON dbo.train_clean (City)
    INCLUDE (Delivery_Time_Minutes);
END;
GO


/*
Index 3:
IX_train_clean_Traffic_Weather

Purpose:
Supports queries grouped or filtered by traffic
and weather conditions.
*/

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_train_clean_Traffic_Weather'
      AND object_id = OBJECT_ID('dbo.train_clean')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_train_clean_Traffic_Weather
    ON dbo.train_clean
    (
        Road_traffic_density,
        Weatherconditions
    )
    INCLUDE (Delivery_Time_Minutes);
END;
GO


/*
============================================================
SECTION 3.1: VALIDATE CREATED INDEXES
============================================================
*/

SELECT
    I.name AS Index_Name,
    I.type_desc AS Index_Type,
    I.is_unique AS Is_Unique,
    I.is_disabled AS Is_Disabled

FROM sys.indexes I

WHERE I.object_id = OBJECT_ID('dbo.train_clean')
  AND I.name IS NOT NULL

ORDER BY I.name;
GO


/*
============================================================
SECTION 4: QUERY PERFORMANCE AND EXECUTION PLAN
============================================================

INSTRUCTIONS:
1. In SSMS, press CTRL + M to enable Actual Execution Plan.
2. Execute the queries below.
3. Review the Execution Plan tab.
4. Review Messages for logical reads and execution time.

Do not assume that an index will always be selected.
SQL Server chooses a plan based on its cost estimates.
*/


-- Performance Test 1: City-based Query

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    City,
    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time

FROM dbo.train_clean

WHERE City IS NOT NULL
  AND Delivery_Time_Minutes IS NOT NULL

GROUP BY City;
GO


-- Performance Test 2: Order Date Query

SELECT
    Order_Date,
    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time

FROM dbo.train_clean

WHERE Order_Date IS NOT NULL
  AND Delivery_Time_Minutes IS NOT NULL

GROUP BY Order_Date;
GO


-- Performance Test 3: Traffic and Weather Query

SELECT
    Road_traffic_density,
    Weatherconditions,
    COUNT(*) AS Total_Orders,

    CAST(
        AVG(Delivery_Time_Minutes)
        AS DECIMAL(10,2)
    ) AS Average_Delivery_Time

FROM dbo.train_clean

WHERE Road_traffic_density IS NOT NULL
  AND Weatherconditions IS NOT NULL
  AND Delivery_Time_Minutes IS NOT NULL

GROUP BY
    Road_traffic_density,
    Weatherconditions;
GO


SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO


/*
============================================================
SECTION 5: FINAL DATABASE OBJECT VALIDATION
============================================================

Check:
- Views
- Stored Procedures
- Indexes
============================================================
*/

-- Validate Views

SELECT
    name AS View_Name,
    type_desc AS Object_Type
FROM sys.objects
WHERE type = 'V'
  AND name IN
  (
      'v_Daily_Delivery_Summary',
      'v_City_Delivery_Performance',
      'v_Traffic_Weather_Summary'
  );
GO


-- Validate Stored Procedures

SELECT
    name AS Procedure_Name,
    type_desc AS Object_Type
FROM sys.objects
WHERE type = 'P'
  AND name IN
  (
      'usp_Get_City_Delivery_Performance',
      'usp_Get_High_Delivery_Time_Orders'
  );
GO


-- Validate Indexes

SELECT
    name AS Index_Name,
    type_desc AS Index_Type
FROM sys.indexes
WHERE object_id = OBJECT_ID('dbo.train_clean')
  AND name IN
  (
      'IX_train_clean_Order_Date',
      'IX_train_clean_City',
      'IX_train_clean_Traffic_Weather'
  );
GO


/*
============================================================
END OF STAGE 7
FOOD DELIVERY TIME ANALYSIS
============================================================
*/

