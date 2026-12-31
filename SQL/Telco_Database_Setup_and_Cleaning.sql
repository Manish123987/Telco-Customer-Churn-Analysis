-- TELCO CUSTOMER CHURN: DATABASE SETUP AND DATA CLEANING
-- MySQL 8.0+. Recovery companion for the original Phases 2 and 3.
-- IMPORTANT: For your existing, completed database, keep this file as documentation.
-- Do NOT rerun the setup or re-import the CSV if the tables already contain records.
-- For a FRESH database: execute section 2.1/2.2, pause and import the source CSV,
-- then execute the validation queries. Continue to cleaning ONLY after verifying
-- 7,043 rows, unique customer IDs and valid data. Never run the entire file blindly.
-- Dataset: https://www.kaggle.com/datasets/blastchar/telco-customer-churn
-- CSV: WA_Fn-UseC_-Telco-Customer-Churn.csv
-- Import via Python pandas/SQLAlchemy using df.to_sql('telco_customers_raw',
-- con=engine, if_exists='append', index=False, chunksize=1000) ONLY ONCE.
-- Use getpass() for the local MySQL password; do not publish credentials.

-- 2.1 / 2.2: Database and raw table.
CREATE DATABASE IF NOT EXISTS customer_churn_analytics;
USE customer_churn_analytics;
CREATE TABLE IF NOT EXISTS telco_customers_raw (
    customerID VARCHAR(20),
    gender VARCHAR(10),
    SeniorCitizen INT,
    Partner VARCHAR(5),
    Dependents VARCHAR(5),
    tenure INT,
    PhoneService VARCHAR(5),
    MultipleLines VARCHAR(25),
    InternetService VARCHAR(20),
    OnlineSecurity VARCHAR(25),
    OnlineBackup VARCHAR(25),
    DeviceProtection VARCHAR(25),
    TechSupport VARCHAR(25),
    StreamingTV VARCHAR(25),
    StreamingMovies VARCHAR(25),
    Contract VARCHAR(25),
    PaperlessBilling VARCHAR(5),
    PaymentMethod VARCHAR(50),
    MonthlyCharges DECIMAL(10,2),
    TotalCharges VARCHAR(30),
    Churn VARCHAR(5)
);

-- 2.3: Verify table structure and raw row count (0 before import).
SELECT DATABASE();
SHOW TABLES;
DESCRIBE telco_customers_raw;
SELECT COUNT(*) AS total_records FROM telco_customers_raw;

-- STOP HERE on a fresh database. Import CSV through Jupyter, then resume below.
-- 2.6: Verify imported data.
SELECT COUNT(*) AS total_records, COUNT(DISTINCT customerID) AS unique_customers,
COUNT(*)-COUNT(DISTINCT customerID) AS duplicate_or_missing_customers
FROM telco_customers_raw;
SELECT * FROM telco_customers_raw LIMIT 5;
SELECT Churn,COUNT(*) AS total_customers,
ROUND(COUNT(*)*100.0/NULLIF((SELECT COUNT(*) FROM telco_customers_raw),0),2) AS percentage
FROM telco_customers_raw GROUP BY Churn;

-- 3.1: NULL checks for all 21 columns.
SELECT COUNT(*) AS total_records,
    SUM(customerID IS NULL) AS missing_customerID,
    SUM(gender IS NULL) AS missing_gender,
    SUM(SeniorCitizen IS NULL) AS missing_SeniorCitizen,
    SUM(Partner IS NULL) AS missing_Partner,
    SUM(Dependents IS NULL) AS missing_Dependents,
    SUM(tenure IS NULL) AS missing_tenure,
    SUM(PhoneService IS NULL) AS missing_PhoneService,
    SUM(MultipleLines IS NULL) AS missing_MultipleLines,
    SUM(InternetService IS NULL) AS missing_InternetService,
    SUM(OnlineSecurity IS NULL) AS missing_OnlineSecurity,
    SUM(OnlineBackup IS NULL) AS missing_OnlineBackup,
    SUM(DeviceProtection IS NULL) AS missing_DeviceProtection,
    SUM(TechSupport IS NULL) AS missing_TechSupport,
    SUM(StreamingTV IS NULL) AS missing_StreamingTV,
    SUM(StreamingMovies IS NULL) AS missing_StreamingMovies,
    SUM(Contract IS NULL) AS missing_Contract,
    SUM(PaperlessBilling IS NULL) AS missing_PaperlessBilling,
    SUM(PaymentMethod IS NULL) AS missing_PaymentMethod,
    SUM(MonthlyCharges IS NULL) AS missing_MonthlyCharges,
    SUM(TotalCharges IS NULL) AS missing_TotalCharges,
    SUM(Churn IS NULL) AS missing_Churn
FROM telco_customers_raw;

-- 3.2: Blank total charges.
SELECT COUNT(*) AS total_records,SUM(TRIM(TotalCharges)='') AS blank_total_charges,
SUM(TotalCharges IS NULL) AS null_total_charges FROM telco_customers_raw;

-- 3.3: Investigate missing charges. Expected: 11 customers of zero tenure.
SELECT customerID,tenure,MonthlyCharges,TotalCharges,Contract,Churn
FROM telco_customers_raw WHERE TRIM(TotalCharges)='' OR TotalCharges IS NULL;

-- 3.4: Customer IDs.
SELECT COUNT(*) AS total_records,COUNT(DISTINCT customerID) AS unique_customers,
SUM(customerID IS NULL) AS missing_ids,SUM(TRIM(customerID)='') AS blank_ids,
SUM(CHAR_LENGTH(TRIM(customerID))<>10) AS invalid_id_length
FROM telco_customers_raw;

-- 3.5: Numeric range checks.
SELECT MIN(tenure) AS min_tenure,MAX(tenure) AS max_tenure,ROUND(AVG(tenure),2) AS avg_tenure,
MIN(MonthlyCharges) AS min_monthly_charges,MAX(MonthlyCharges) AS max_monthly_charges,
ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,SUM(tenure<0) AS negative_tenure,
SUM(MonthlyCharges<0) AS negative_monthly_charges FROM telco_customers_raw;

-- 3.6: Invalid text charges. Expected zero rows; stop if invalid values are found.
SELECT customerID,TotalCharges FROM telco_customers_raw
WHERE TotalCharges IS NOT NULL AND TRIM(TotalCharges)<>''
AND TRIM(TotalCharges) NOT REGEXP '^[0-9]+([.][0-9]+)?$';

-- 3.7: Categorical values.
SELECT DISTINCT gender FROM telco_customers_raw;
SELECT DISTINCT SeniorCitizen FROM telco_customers_raw;
SELECT DISTINCT Partner FROM telco_customers_raw;
SELECT DISTINCT Dependents FROM telco_customers_raw;
SELECT DISTINCT PhoneService FROM telco_customers_raw;
SELECT DISTINCT MultipleLines FROM telco_customers_raw;
SELECT DISTINCT InternetService FROM telco_customers_raw;
SELECT DISTINCT OnlineSecurity FROM telco_customers_raw;
SELECT DISTINCT OnlineBackup FROM telco_customers_raw;
SELECT DISTINCT DeviceProtection FROM telco_customers_raw;
SELECT DISTINCT TechSupport FROM telco_customers_raw;
SELECT DISTINCT StreamingTV FROM telco_customers_raw;
SELECT DISTINCT StreamingMovies FROM telco_customers_raw;
SELECT DISTINCT Contract FROM telco_customers_raw;
SELECT DISTINCT PaperlessBilling FROM telco_customers_raw;
SELECT DISTINCT PaymentMethod FROM telco_customers_raw;
SELECT DISTINCT Churn FROM telco_customers_raw;

-- 3.8-3.10: Clean table + primary key + engineered features.
-- A fresh-build equivalent of the original CREATE TABLE, ALTER TABLE and UPDATE
-- steps. An explicit schema preserves DECIMAL(10,2) and avoids changing the raw table.
-- This block deliberately stops on an existing clean table; do not rerun it
-- on your completed database. Execute only after the raw validation passes.
CREATE TABLE telco_customers_clean (
    customerID VARCHAR(20) NOT NULL,
    gender VARCHAR(10),
    SeniorCitizen INT,
    Partner VARCHAR(5),
    Dependents VARCHAR(5),
    tenure INT,
    PhoneService VARCHAR(5),
    MultipleLines VARCHAR(25),
    InternetService VARCHAR(20),
    OnlineSecurity VARCHAR(25),
    OnlineBackup VARCHAR(25),
    DeviceProtection VARCHAR(25),
    TechSupport VARCHAR(25),
    StreamingTV VARCHAR(25),
    StreamingMovies VARCHAR(25),
    Contract VARCHAR(25),
    PaperlessBilling VARCHAR(5),
    PaymentMethod VARCHAR(50),
    MonthlyCharges DECIMAL(10,2),
    TotalCharges DECIMAL(10,2),
    Churn VARCHAR(5),
    tenure_group VARCHAR(20),
    churn_flag INT,
    customer_status VARCHAR(15),
    estimated_monthly_revenue_lost DECIMAL(10,2),
    tenure_group_sort INT,
    PRIMARY KEY (customerID)
);
INSERT INTO telco_customers_clean (
customerID, gender, SeniorCitizen, Partner, Dependents, tenure, PhoneService, MultipleLines, InternetService, OnlineSecurity, OnlineBackup, DeviceProtection, TechSupport, StreamingTV, StreamingMovies, Contract, PaperlessBilling, PaymentMethod, MonthlyCharges, TotalCharges, Churn,
    tenure_group,churn_flag,customer_status,estimated_monthly_revenue_lost,tenure_group_sort
)
SELECT
TRIM(customerID) AS customerID,
    TRIM(gender) AS gender,
    SeniorCitizen,
    TRIM(Partner) AS Partner,
    TRIM(Dependents) AS Dependents,
    tenure,
    TRIM(PhoneService) AS PhoneService,
    TRIM(MultipleLines) AS MultipleLines,
    TRIM(InternetService) AS InternetService,
    TRIM(OnlineSecurity) AS OnlineSecurity,
    TRIM(OnlineBackup) AS OnlineBackup,
    TRIM(DeviceProtection) AS DeviceProtection,
    TRIM(TechSupport) AS TechSupport,
    TRIM(StreamingTV) AS StreamingTV,
    TRIM(StreamingMovies) AS StreamingMovies,
    TRIM(Contract) AS Contract,
    TRIM(PaperlessBilling) AS PaperlessBilling,
    TRIM(PaymentMethod) AS PaymentMethod,
    MonthlyCharges,
    CASE WHEN (TotalCharges IS NULL OR TRIM(TotalCharges)='') AND tenure=0 THEN 0.00 ELSE CAST(NULLIF(TRIM(TotalCharges),'') AS DECIMAL(10,2)) END AS TotalCharges,
    TRIM(Churn) AS Churn,
    CASE WHEN tenure=0 THEN '0 Months' WHEN tenure BETWEEN 1 AND 12 THEN '1-12 Months' WHEN tenure BETWEEN 13 AND 24 THEN '13-24 Months' WHEN tenure BETWEEN 25 AND 36 THEN '25-36 Months' WHEN tenure BETWEEN 37 AND 48 THEN '37-48 Months' WHEN tenure BETWEEN 49 AND 60 THEN '49-60 Months' WHEN tenure BETWEEN 61 AND 72 THEN '61-72 Months' ELSE 'Unknown' END AS tenure_group,
    CASE WHEN TRIM(Churn)='Yes' THEN 1 WHEN TRIM(Churn)='No' THEN 0 ELSE NULL END AS churn_flag,
    CASE WHEN TRIM(Churn)='Yes' THEN 'Churned' WHEN TRIM(Churn)='No' THEN 'Non-Churned' ELSE 'Unknown' END AS customer_status,
    CASE WHEN TRIM(Churn)='Yes' THEN MonthlyCharges WHEN TRIM(Churn)='No' THEN 0 ELSE NULL END AS estimated_monthly_revenue_lost,
    CASE WHEN tenure=0 THEN 0 WHEN tenure BETWEEN 1 AND 12 THEN 1 WHEN tenure BETWEEN 13 AND 24 THEN 2 WHEN tenure BETWEEN 25 AND 36 THEN 3 WHEN tenure BETWEEN 37 AND 48 THEN 4 WHEN tenure BETWEEN 49 AND 60 THEN 5 WHEN tenure BETWEEN 61 AND 72 THEN 6 ELSE 7 END AS tenure_group_sort
FROM telco_customers_raw;

-- Cleaning assumption: the source's missing total charges for zero-tenure
-- customers are represented as zero; missing charges at other tenures stay NULL.

-- 3.11: Final validation.
SELECT COUNT(*) AS total_records,COUNT(DISTINCT customerID) AS unique_customers,
COUNT(*)-COUNT(DISTINCT customerID) AS duplicate_customers,
SUM(TotalCharges IS NULL) AS missing_total_charges,SUM(TotalCharges=0) AS zero_total_charges
FROM telco_customers_clean;
DESCRIBE telco_customers_clean;
SELECT COUNT(*) AS total_columns FROM information_schema.columns
WHERE table_schema='customer_churn_analytics' AND table_name='telco_customers_clean';
SELECT tenure_group,COUNT(*) AS total_customers FROM telco_customers_clean
GROUP BY tenure_group,tenure_group_sort ORDER BY tenure_group_sort;
SELECT Churn,churn_flag,customer_status,COUNT(*) AS total_customers
FROM telco_customers_clean GROUP BY Churn,churn_flag,customer_status;
SELECT SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost
FROM telco_customers_clean;
SELECT * FROM telco_customers_clean LIMIT 10;
-- Expected 7,043 rows, 26 columns, 1,869 churned and 5,174 non-churned customers.
-- After successful verification, use the analysis script for Phases 4.1-4.12.
