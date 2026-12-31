-- TELCO CUSTOMER CHURN, RETENTION & REVENUE IMPACT ANALYSIS
-- Reconstructed from our project conversation; MySQL 8.0+.
-- This script assumes telco_customers_clean already exists (7,043 rows, 26 columns).
-- All 113 numbered analysis tasks are included. Some equivalent queries are consolidated
-- or reformatted; outputs may contain extra useful columns compared with the conversation.
-- No DROP, DELETE, TRUNCATE, INSERT or UPDATE statements in this analysis script.
-- CREATE OR REPLACE VIEW changes the seven named project views. If you customized
-- these views, save their definitions first. Run SELECT queries individually if desired.
-- For a fresh database, use Telco_Database_Setup_and_Cleaning.sql first, then this file.
-- Dataset: https://www.kaggle.com/datasets/blastchar/telco-customer-churn
-- Churn percentages are snapshot proportions, not historical retention or survival rates.
-- Lost revenue is estimated subscription exposure, not audited loss; annualized scenarios
-- assume fixed charges and no recovery. Heuristics and thresholds are not validated predictions.
-- Avoid target-derived columns as ML inputs. No passwords are stored in this file.

USE customer_churn_analytics;

-- ============================================================
-- 4.1 Overall business KPIs
-- ============================================================


-- Query 1: Total customers
SELECT COUNT(DISTINCT customerID) AS total_customers FROM telco_customers_clean;


-- Query 2: Churned and non-churned customers
SELECT COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers FROM telco_customers_clean;


-- Query 3: Churn and non-churn rates
SELECT ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(1-churn_flag)*100,2) AS non_churn_rate FROM telco_customers_clean;


-- Query 4: Average tenure
SELECT ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(CASE WHEN churn_flag=1 THEN tenure END),2) AS avg_churned_tenure, ROUND(AVG(CASE WHEN churn_flag=0 THEN tenure END),2) AS avg_non_churned_tenure FROM telco_customers_clean;


-- Query 5: Average monthly_charges
SELECT ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges, ROUND(AVG(CASE WHEN churn_flag=1 THEN MonthlyCharges END),2) AS avg_churned_monthly_charges, ROUND(AVG(CASE WHEN churn_flag=0 THEN MonthlyCharges END),2) AS avg_non_churned_monthly_charges FROM telco_customers_clean;


-- Query 6: Monthly subscription revenue
SELECT SUM(MonthlyCharges) AS total_monthly_subscription_value, SUM(CASE WHEN churn_flag=0 THEN MonthlyCharges ELSE 0 END) AS non_churned_monthly_revenue, SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean;


-- Query 7: Annualized revenue loss
SELECT SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost, SUM(estimated_monthly_revenue_lost)*12 AS estimated_annualized_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage FROM telco_customers_clean;


-- Query 8: Historical charges
SELECT SUM(TotalCharges) AS total_historical_charges, SUM(CASE WHEN churn_flag=1 THEN TotalCharges ELSE 0 END) AS churned_customer_historical_charges, SUM(CASE WHEN churn_flag=0 THEN TotalCharges ELSE 0 END) AS non_churned_customer_historical_charges FROM telco_customers_clean;


-- ============================================================
-- 4.2 Customer tenure analysis
-- ============================================================


-- Query 1: Customer distribution
SELECT tenure_group, COUNT(*) AS total_customers, ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM telco_customers_clean),2) AS customer_percentage FROM telco_customers_clean GROUP BY tenure_group, tenure_group_sort ORDER BY tenure_group_sort;


-- Query 2: Tenure-group churn
SELECT tenure_group, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(1-churn_flag)*100,2) AS non_churn_rate FROM telco_customers_clean GROUP BY tenure_group,tenure_group_sort ORDER BY tenure_group_sort;


-- Query 3: Individual tenure months
SELECT tenure AS tenure_month, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate FROM telco_customers_clean GROUP BY tenure ORDER BY tenure;


-- Query 4: Top 10 tenure months
SELECT tenure AS tenure_month, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate FROM telco_customers_clean WHERE tenure>0 GROUP BY tenure HAVING COUNT(*)>=30 ORDER BY churn_rate DESC, tenure LIMIT 10;


-- Query 5: Rank tenure groups
WITH analysis AS (
    SELECT tenure_group, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost
    FROM telco_customers_clean WHERE tenure>0 GROUP BY tenure_group
)
SELECT *, DENSE_RANK() OVER(ORDER BY churn_rate DESC) AS churn_rank,
    DENSE_RANK() OVER(ORDER BY estimated_monthly_revenue_lost DESC) AS revenue_loss_rank
FROM analysis ORDER BY churn_rank;


-- Query 6: Consecutive tenure group differences
WITH analysis AS (SELECT tenure_group, tenure_group_sort, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate FROM telco_customers_clean WHERE tenure>0 GROUP BY tenure_group,tenure_group_sort),
comp AS (SELECT *, LAG(churn_rate) OVER(ORDER BY tenure_group_sort) AS previous_group_churn_rate FROM analysis)
SELECT *, ROUND(churn_rate-previous_group_churn_rate,2) AS churn_rate_difference FROM comp ORDER BY tenure_group_sort;


-- Query 7: Revenue loss by tenure
SELECT tenure_group, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(MonthlyCharges),2) AS monthly_subscription_value, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*12,2) AS estimated_annualized_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage FROM telco_customers_clean GROUP BY tenure_group, tenure_group_sort ORDER BY estimated_monthly_revenue_lost DESC;


-- Query 8: Contribution to total churn
WITH analysis AS (
    SELECT tenure_group, tenure_group_sort, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(estimated_monthly_revenue_lost) AS monthly_revenue_lost
    FROM telco_customers_clean GROUP BY tenure_group, tenure_group_sort
)
SELECT tenure_group, total_customers, churned_customers,
    ROUND(churned_customers*100.0/NULLIF(SUM(churned_customers) OVER(),0),2) AS churn_contribution_percentage,
    ROUND(monthly_revenue_lost*100.0/NULLIF(SUM(monthly_revenue_lost) OVER(),0),2) AS revenue_loss_contribution
FROM analysis ORDER BY tenure_group_sort;


-- ============================================================
-- 4.3 Contract-wise churn analysis
-- ============================================================


-- Query 1: Distribution
SELECT Contract, COUNT(*) AS total_customers, ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM telco_customers_clean),2) AS customer_percentage FROM telco_customers_clean GROUP BY Contract ORDER BY total_customers DESC;


-- Query 2: Contract churn
SELECT Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(1-churn_flag)*100,2) AS non_churn_rate FROM telco_customers_clean  GROUP BY Contract  ORDER BY churn_rate DESC;


-- Query 3: Average tenure
SELECT Contract, COUNT(*) AS total_customers,
    ROUND(AVG(tenure),2) AS avg_tenure,
    ROUND(AVG(CASE WHEN churn_flag=1 THEN tenure END),2) AS avg_churned_tenure,
    ROUND(AVG(CASE WHEN churn_flag=0 THEN tenure END),2) AS avg_non_churned_tenure,
    ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,
    ROUND(AVG(TotalCharges),2) AS avg_historical_charges,
    ROUND(AVG(CASE WHEN churn_flag=1 THEN MonthlyCharges END),2) AS avg_churned_monthly_charges,
    ROUND(AVG(CASE WHEN churn_flag=0 THEN MonthlyCharges END),2) AS avg_non_churned_monthly_charges
FROM telco_customers_clean GROUP BY Contract;


-- Query 4: Average charges
SELECT Contract, COUNT(*) AS total_customers,
    ROUND(AVG(tenure),2) AS avg_tenure,
    ROUND(AVG(CASE WHEN churn_flag=1 THEN tenure END),2) AS avg_churned_tenure,
    ROUND(AVG(CASE WHEN churn_flag=0 THEN tenure END),2) AS avg_non_churned_tenure,
    ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,
    ROUND(AVG(TotalCharges),2) AS avg_historical_charges,
    ROUND(AVG(CASE WHEN churn_flag=1 THEN MonthlyCharges END),2) AS avg_churned_monthly_charges,
    ROUND(AVG(CASE WHEN churn_flag=0 THEN MonthlyCharges END),2) AS avg_non_churned_monthly_charges
FROM telco_customers_clean GROUP BY Contract;


-- Query 5: Revenue loss
SELECT Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(MonthlyCharges),2) AS monthly_subscription_value, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*12,2) AS estimated_annualized_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage FROM telco_customers_clean GROUP BY Contract ORDER BY estimated_monthly_revenue_lost DESC;


-- Query 6: Contract and tenure
SELECT Contract, tenure_group, tenure_group_sort, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY Contract, tenure_group, tenure_group_sort  ORDER BY Contract, tenure_group_sort;


-- Query 7: Contract ranking
WITH analysis AS (
    SELECT Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost
    FROM telco_customers_clean  GROUP BY Contract
)
SELECT *, DENSE_RANK() OVER(ORDER BY churn_rate DESC) AS churn_rank,
    DENSE_RANK() OVER(ORDER BY estimated_monthly_revenue_lost DESC) AS revenue_loss_rank
FROM analysis ORDER BY churn_rank;


-- Query 8: Contribution
WITH analysis AS (
    SELECT Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(estimated_monthly_revenue_lost) AS monthly_revenue_lost
    FROM telco_customers_clean GROUP BY Contract
)
SELECT Contract, total_customers, churned_customers,
    ROUND(churned_customers*100.0/NULLIF(SUM(churned_customers) OVER(),0),2) AS churn_contribution_percentage,
    ROUND(monthly_revenue_lost*100.0/NULLIF(SUM(monthly_revenue_lost) OVER(),0),2) AS revenue_loss_contribution
FROM analysis ORDER BY churn_contribution_percentage DESC;


-- ============================================================
-- 4.4 Customer demographic analysis
-- ============================================================


-- Query 1: Gender
SELECT gender, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges FROM telco_customers_clean  GROUP BY gender  ORDER BY churn_rate DESC;


-- Query 2: Senior citizen
WITH demographic AS (SELECT *, CASE WHEN SeniorCitizen=1 THEN 'Senior Citizen' WHEN SeniorCitizen=0 THEN 'Non-Senior Citizen' ELSE 'Unknown' END AS age_category FROM telco_customers_clean ) SELECT age_category, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure FROM demographic  GROUP BY age_category  ORDER BY churn_rate DESC;


-- Query 3: Partner
SELECT Partner, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure FROM telco_customers_clean  GROUP BY Partner  ORDER BY churn_rate DESC;


-- Query 4: Dependents
SELECT Dependents, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure FROM telco_customers_clean  GROUP BY Dependents  ORDER BY churn_rate DESC;


-- Query 5: Combined demographics
WITH demographic AS (SELECT *, CASE WHEN Partner='Yes' AND Dependents='Yes' THEN 'Partner and Dependents' WHEN Partner='Yes' AND Dependents='No' THEN 'Partner Only' WHEN Partner='No' AND Dependents='Yes' THEN 'Dependents Only' WHEN Partner='No' AND Dependents='No' THEN 'Neither Partner nor Dependents' ELSE 'Unknown' END AS demographic_segment FROM telco_customers_clean ) SELECT demographic_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges FROM demographic  GROUP BY demographic_segment  ORDER BY churn_rate DESC;


-- Query 6: Senior citizen and contract
WITH demographic AS (SELECT *, CASE WHEN SeniorCitizen=1 THEN 'Senior Citizen' WHEN SeniorCitizen=0 THEN 'Non-Senior Citizen' ELSE 'Unknown' END AS age_category FROM telco_customers_clean) SELECT age_category, Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM demographic  GROUP BY age_category, Contract  ORDER BY churn_rate DESC;


-- Query 7: Demographic revenue loss
SELECT SeniorCitizen, Partner, Dependents, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(MonthlyCharges),2) AS monthly_subscription_value, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*12,2) AS estimated_annualized_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage FROM telco_customers_clean GROUP BY SeniorCitizen, Partner, Dependents ORDER BY estimated_monthly_revenue_lost DESC;


-- Query 8: Demographic ranking
WITH analysis AS (SELECT SeniorCitizen, Partner, Dependents, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY SeniorCitizen, Partner, Dependents HAVING COUNT(*)>=30)
SELECT *, DENSE_RANK() OVER(ORDER BY churn_rate DESC) AS churn_rank,
DENSE_RANK() OVER(ORDER BY estimated_monthly_revenue_lost DESC) AS revenue_loss_rank,
ROUND(churned_customers*100.0/NULLIF((SELECT SUM(churn_flag) FROM telco_customers_clean),0),2) AS overall_churn_contribution
FROM analysis ORDER BY churn_rank;


-- ============================================================
-- 4.5 Internet and phone services
-- ============================================================


-- Query 1: Internet service distribution
SELECT InternetService, COUNT(*) AS total_customers, ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM telco_customers_clean),2) AS customer_percentage FROM telco_customers_clean GROUP BY InternetService ORDER BY total_customers DESC;


-- Query 2: Internet churn
SELECT InternetService, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(1-churn_flag)*100,2) AS non_churn_rate FROM telco_customers_clean  GROUP BY InternetService  ORDER BY churn_rate DESC;


-- Query 3: Phone service
SELECT PhoneService, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges FROM telco_customers_clean  GROUP BY PhoneService  ORDER BY churn_rate DESC;


-- Query 4: Multiple lines
SELECT MultipleLines, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges FROM telco_customers_clean  GROUP BY MultipleLines  ORDER BY churn_rate DESC;


-- Query 5: Internet revenue loss
SELECT InternetService, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(MonthlyCharges),2) AS monthly_subscription_value, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*12,2) AS estimated_annualized_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage FROM telco_customers_clean GROUP BY InternetService ORDER BY estimated_monthly_revenue_lost DESC;


-- Query 6: Internet and contract
SELECT InternetService, Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY InternetService, Contract  ORDER BY churn_rate DESC;


-- Query 7: Internet and tenure
SELECT InternetService, tenure_group, tenure_group_sort, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY InternetService, tenure_group, tenure_group_sort  ORDER BY InternetService, tenure_group_sort;


-- Query 8: Combined service segments
WITH service_segments AS (SELECT *, CASE WHEN PhoneService='Yes' AND InternetService<>'No' THEN 'Phone and Internet' WHEN PhoneService='Yes' AND InternetService='No' THEN 'Phone Only' WHEN PhoneService='No' AND InternetService<>'No' THEN 'Internet Only' ELSE 'Neither Service' END AS service_segment FROM telco_customers_clean ) SELECT service_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM service_segments  GROUP BY service_segment  ORDER BY churn_rate DESC;


-- Query 9: Internet ranking and contribution
WITH a AS (SELECT InternetService, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY InternetService)
SELECT *, DENSE_RANK() OVER(ORDER BY churn_rate DESC) AS churn_rank,
DENSE_RANK() OVER(ORDER BY estimated_monthly_revenue_lost DESC) AS revenue_loss_rank,
ROUND(churned_customers*100.0/NULLIF(SUM(churned_customers) OVER(),0),2) AS churn_contribution_percentage,
ROUND(estimated_monthly_revenue_lost*100.0/NULLIF(SUM(estimated_monthly_revenue_lost) OVER(),0),2) AS revenue_loss_contribution
FROM a ORDER BY churn_rank;


-- ============================================================
-- 4.6 Additional service churn analysis
-- ============================================================


-- Query 1: Online Security
SELECT OnlineSecurity, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY OnlineSecurity  ORDER BY churn_rate DESC;


-- Query 2: Online Backup
SELECT OnlineBackup, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY OnlineBackup  ORDER BY churn_rate DESC;


-- Query 3: Device Protection
SELECT DeviceProtection, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY DeviceProtection  ORDER BY churn_rate DESC;


-- Query 4: Tech Support
SELECT TechSupport, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY TechSupport  ORDER BY churn_rate DESC;


-- Query 5: Streaming TV
SELECT StreamingTV, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY StreamingTV  ORDER BY churn_rate DESC;


-- Query 6: Streaming Movies
SELECT StreamingMovies, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY StreamingMovies  ORDER BY churn_rate DESC;


-- Query 7: Unpivot additional services
WITH service_data AS (SELECT customerID,churn_flag,'Online Security' AS service_name,OnlineSecurity AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Online Backup' AS service_name,OnlineBackup AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Device Protection' AS service_name,DeviceProtection AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Tech Support' AS service_name,TechSupport AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Streaming TV' AS service_name,StreamingTV AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Streaming Movies' AS service_name,StreamingMovies AS subscription_status FROM telco_customers_clean) SELECT service_name, subscription_status, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate FROM service_data WHERE subscription_status IN ('Yes','No') GROUP BY service_name, subscription_status ORDER BY service_name, subscription_status;


-- Query 8: Additional service count
SELECT customerID, InternetService, (CASE WHEN OnlineSecurity='Yes' THEN 1 ELSE 0 END + CASE WHEN OnlineBackup='Yes' THEN 1 ELSE 0 END + CASE WHEN DeviceProtection='Yes' THEN 1 ELSE 0 END + CASE WHEN TechSupport='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingTV='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingMovies='Yes' THEN 1 ELSE 0 END) AS additional_service_count FROM telco_customers_clean LIMIT 20;


-- Query 9: Churn by service count
WITH service_count AS (SELECT *, (CASE WHEN OnlineSecurity='Yes' THEN 1 ELSE 0 END + CASE WHEN OnlineBackup='Yes' THEN 1 ELSE 0 END + CASE WHEN DeviceProtection='Yes' THEN 1 ELSE 0 END + CASE WHEN TechSupport='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingTV='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingMovies='Yes' THEN 1 ELSE 0 END) AS additional_service_count FROM telco_customers_clean WHERE InternetService<>'No') SELECT additional_service_count, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM service_count  GROUP BY additional_service_count  ORDER BY additional_service_count;


-- Query 10: Service bundle segmentation
WITH counts AS (SELECT *, (CASE WHEN OnlineSecurity='Yes' THEN 1 ELSE 0 END + CASE WHEN OnlineBackup='Yes' THEN 1 ELSE 0 END + CASE WHEN DeviceProtection='Yes' THEN 1 ELSE 0 END + CASE WHEN TechSupport='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingTV='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingMovies='Yes' THEN 1 ELSE 0 END) AS additional_service_count FROM telco_customers_clean), segments AS (SELECT *, CASE WHEN InternetService='No' THEN 'No Internet' WHEN additional_service_count=0 THEN 'Basic' WHEN additional_service_count BETWEEN 1 AND 2 THEN 'Standard' WHEN additional_service_count BETWEEN 3 AND 4 THEN 'Advanced' WHEN additional_service_count BETWEEN 5 AND 6 THEN 'Premium' ELSE 'Unknown' END AS service_bundle FROM counts) SELECT service_bundle, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM segments  GROUP BY service_bundle  ORDER BY churn_rate DESC;


-- Query 11: Rank service differences
WITH service_data AS (SELECT customerID,churn_flag,'Online Security' AS service_name,OnlineSecurity AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Online Backup' AS service_name,OnlineBackup AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Device Protection' AS service_name,DeviceProtection AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Tech Support' AS service_name,TechSupport AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Streaming TV' AS service_name,StreamingTV AS subscription_status FROM telco_customers_clean
UNION ALL
SELECT customerID,churn_flag,'Streaming Movies' AS service_name,StreamingMovies AS subscription_status FROM telco_customers_clean),
a AS (SELECT service_name, AVG(CASE WHEN subscription_status='Yes' THEN churn_flag END)*100 AS subscribed_churn_rate, AVG(CASE WHEN subscription_status='No' THEN churn_flag END)*100 AS not_subscribed_churn_rate FROM service_data GROUP BY service_name)
SELECT service_name, ROUND(subscribed_churn_rate,2) AS subscribed_churn_rate, ROUND(not_subscribed_churn_rate,2) AS not_subscribed_churn_rate,
ROUND(not_subscribed_churn_rate-subscribed_churn_rate,2) AS churn_rate_difference,
DENSE_RANK() OVER(ORDER BY not_subscribed_churn_rate-subscribed_churn_rate DESC) AS service_rank
FROM a ORDER BY service_rank;


-- ============================================================
-- 4.7 Payment method and paperless billing
-- ============================================================


-- Query 1: Payment distribution
SELECT PaymentMethod, COUNT(*) AS total_customers, ROUND(COUNT(*)*100.0/(SELECT COUNT(*) FROM telco_customers_clean),2) AS customer_percentage FROM telco_customers_clean GROUP BY PaymentMethod ORDER BY total_customers DESC;


-- Query 2: Payment churn
SELECT PaymentMethod, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(1-churn_flag)*100,2) AS non_churn_rate FROM telco_customers_clean  GROUP BY PaymentMethod  ORDER BY churn_rate DESC;


-- Query 3: Automatic versus non-automatic
WITH payment_segments AS (SELECT *, CASE WHEN PaymentMethod IN ('Bank transfer (automatic)','Credit card (automatic)') THEN 'Automatic Payment' WHEN PaymentMethod IN ('Electronic check','Mailed check') THEN 'Non-Automatic Payment' ELSE 'Unknown' END AS payment_category FROM telco_customers_clean ) SELECT payment_category, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges FROM payment_segments  GROUP BY payment_category  ORDER BY churn_rate DESC;


-- Query 4: Paperless billing
SELECT PaperlessBilling, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges FROM telco_customers_clean  GROUP BY PaperlessBilling  ORDER BY churn_rate DESC;


-- Query 5: Average charges and tenure
SELECT PaymentMethod, COUNT(*) AS total_customers,
    ROUND(AVG(tenure),2) AS avg_tenure,
    ROUND(AVG(CASE WHEN churn_flag=1 THEN tenure END),2) AS avg_churned_tenure,
    ROUND(AVG(CASE WHEN churn_flag=0 THEN tenure END),2) AS avg_non_churned_tenure,
    ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,
    ROUND(AVG(TotalCharges),2) AS avg_historical_charges,
    ROUND(AVG(CASE WHEN churn_flag=1 THEN MonthlyCharges END),2) AS avg_churned_monthly_charges,
    ROUND(AVG(CASE WHEN churn_flag=0 THEN MonthlyCharges END),2) AS avg_non_churned_monthly_charges
FROM telco_customers_clean GROUP BY PaymentMethod;


-- Query 6: Payment revenue loss
SELECT PaymentMethod, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(MonthlyCharges),2) AS monthly_subscription_value, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*12,2) AS estimated_annualized_revenue_lost, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage FROM telco_customers_clean GROUP BY PaymentMethod ORDER BY estimated_monthly_revenue_lost DESC;


-- Query 7: Payment and contract
SELECT PaymentMethod, Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY PaymentMethod, Contract  ORDER BY churn_rate DESC;


-- Query 8: Payment and billing
SELECT PaymentMethod, PaperlessBilling, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean  GROUP BY PaymentMethod, PaperlessBilling  ORDER BY churn_rate DESC;


-- Query 9: Payment ranking and contribution
WITH a AS (SELECT PaymentMethod, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY PaymentMethod)
SELECT *, DENSE_RANK() OVER(ORDER BY churn_rate DESC) AS churn_rank,
DENSE_RANK() OVER(ORDER BY estimated_monthly_revenue_lost DESC) AS revenue_loss_rank,
ROUND(churned_customers*100.0/NULLIF(SUM(churned_customers) OVER(),0),2) AS churn_contribution_percentage,
ROUND(estimated_monthly_revenue_lost*100.0/NULLIF(SUM(estimated_monthly_revenue_lost) OVER(),0),2) AS revenue_loss_contribution
FROM a ORDER BY churn_rank;


-- Query 10: Company benchmark
WITH segment AS (SELECT PaymentMethod, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, AVG(churn_flag)*100 AS churn_rate FROM telco_customers_clean GROUP BY PaymentMethod),
overall AS (SELECT AVG(churn_flag)*100 AS overall_churn_rate FROM telco_customers_clean)
SELECT s.PaymentMethod, s.total_customers, s.churned_customers, ROUND(s.churn_rate,2) AS churn_rate, ROUND(o.overall_churn_rate,2) AS overall_churn_rate,
ROUND(s.churn_rate-o.overall_churn_rate,2) AS churn_rate_difference,
ROUND(s.churn_rate/NULLIF(o.overall_churn_rate,0),2) AS relative_churn_ratio
FROM segment s CROSS JOIN overall o ORDER BY s.churn_rate DESC;


-- ============================================================
-- 4.8 Advanced revenue loss and financial impact
-- ============================================================


-- Query 1: Overall financial KPIs
SELECT COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,SUM(MonthlyCharges) AS total_monthly_subscription_value,SUM(CASE WHEN churn_flag=0 THEN MonthlyCharges ELSE 0 END) AS active_customer_monthly_revenue,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost,SUM(estimated_monthly_revenue_lost)*12 AS estimated_annualized_revenue_lost,SUM(TotalCharges) AS total_historical_charges FROM telco_customers_clean;


-- Query 2: Churn versus loss percentage
SELECT ROUND(AVG(churn_flag)*100,2) AS customer_churn_rate, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage, ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0)-AVG(churn_flag)*100,2) AS percentage_point_difference FROM telco_customers_clean;


-- Query 3: Spending segmentation
WITH revenue_segments AS (SELECT *, CASE WHEN MonthlyCharges<35 THEN 'Low Value' WHEN MonthlyCharges<70 THEN 'Medium Value' WHEN MonthlyCharges<100 THEN 'High Value' ELSE 'Premium Value' END AS revenue_segment FROM telco_customers_clean ) SELECT revenue_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges, SUM(MonthlyCharges) AS monthly_subscription_value, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM revenue_segments  GROUP BY revenue_segment  ORDER BY avg_monthly_charges;


-- Query 4: Revenue quartiles
WITH quartiles AS (SELECT *, NTILE(4) OVER(ORDER BY MonthlyCharges,customerID) AS revenue_quartile FROM telco_customers_clean ) SELECT revenue_quartile, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, MIN(MonthlyCharges) AS minimum_charges, MAX(MonthlyCharges) AS maximum_charges, ROUND(AVG(MonthlyCharges),2) AS avg_charges, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM quartiles  GROUP BY revenue_quartile  ORDER BY revenue_quartile;


-- Query 5: Top ten churned customers by charges
SELECT customerID,tenure,Contract,InternetService,PaymentMethod,MonthlyCharges,TotalCharges,estimated_monthly_revenue_lost,MonthlyCharges*12 AS estimated_annualized_revenue_lost FROM telco_customers_clean WHERE churn_flag=1 ORDER BY MonthlyCharges DESC,customerID LIMIT 10;


-- Query 6: Revenue and contract
WITH segments AS (SELECT *, CASE WHEN MonthlyCharges<35 THEN 'Low Value' WHEN MonthlyCharges<70 THEN 'Medium Value' WHEN MonthlyCharges<100 THEN 'High Value' ELSE 'Premium Value' END AS revenue_segment FROM telco_customers_clean) SELECT revenue_segment, Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost, SUM(estimated_monthly_revenue_lost)*12 AS estimated_annualized_revenue_lost FROM segments  GROUP BY revenue_segment, Contract  ORDER BY estimated_monthly_revenue_lost DESC;


-- Query 7: Pareto curve
WITH ranked AS (
SELECT customerID,estimated_monthly_revenue_lost, ROW_NUMBER() OVER(ORDER BY estimated_monthly_revenue_lost DESC,customerID) AS customer_rank,
COUNT(*) OVER() AS total_customers, SUM(estimated_monthly_revenue_lost) OVER() AS total_revenue,
SUM(estimated_monthly_revenue_lost) OVER(ORDER BY estimated_monthly_revenue_lost DESC,customerID ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue
FROM telco_customers_clean WHERE churn_flag=1
)SELECT customerID,customer_rank,estimated_monthly_revenue_lost,ROUND(customer_rank*100.0/total_customers,2) AS cumulative_customer_percentage,ROUND(cumulative_revenue*100.0/NULLIF(total_revenue,0),2) AS cumulative_revenue_percentage FROM ranked ORDER BY customer_rank;


-- Query 8: Minimum customers accounting for 80% loss
WITH ranked AS (
SELECT customerID,estimated_monthly_revenue_lost, ROW_NUMBER() OVER(ORDER BY estimated_monthly_revenue_lost DESC,customerID) AS customer_rank,
COUNT(*) OVER() AS total_customers, SUM(estimated_monthly_revenue_lost) OVER() AS total_revenue,
SUM(estimated_monthly_revenue_lost) OVER(ORDER BY estimated_monthly_revenue_lost DESC,customerID ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue
FROM telco_customers_clean WHERE churn_flag=1
) SELECT customer_rank AS customers_required,total_customers,ROUND(customer_rank*100.0/total_customers,2) AS customer_percentage,cumulative_revenue,ROUND(cumulative_revenue*100.0/NULLIF(total_revenue,0),2) AS revenue_contribution_percentage FROM ranked WHERE total_revenue>0 AND cumulative_revenue>=total_revenue*0.8 ORDER BY customer_rank LIMIT 1;


-- Query 9: Revenue recovery scenarios
WITH revenue_loss AS (SELECT SUM(estimated_monthly_revenue_lost) AS monthly_revenue_lost FROM telco_customers_clean),
scenarios AS (SELECT 5 AS recovery_percentage UNION ALL SELECT 10 UNION ALL SELECT 15 UNION ALL SELECT 20 UNION ALL SELECT 25)
SELECT recovery_percentage,ROUND(monthly_revenue_lost*recovery_percentage/100,2) AS potential_monthly_revenue_recovered,
ROUND(monthly_revenue_lost*recovery_percentage/100*12,2) AS potential_annualized_revenue_recovered,
ROUND(monthly_revenue_lost*(1-recovery_percentage/100),2) AS remaining_monthly_revenue_loss
FROM revenue_loss CROSS JOIN scenarios ORDER BY recovery_percentage;


-- Query 10: Financial impact ranking
WITH a AS (SELECT Contract,InternetService,COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate,ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY Contract,InternetService)
SELECT *, estimated_monthly_revenue_lost*12 AS annualized_revenue_lost,
DENSE_RANK() OVER(ORDER BY estimated_monthly_revenue_lost DESC) AS financial_impact_rank,
DENSE_RANK() OVER(ORDER BY churn_rate DESC) AS churn_rate_rank,
ROUND(estimated_monthly_revenue_lost*100.0/NULLIF(SUM(estimated_monthly_revenue_lost) OVER(),0),2) AS revenue_loss_contribution
FROM a ORDER BY financial_impact_rank;


-- ============================================================
-- 4.9 Advanced customer segmentation
-- ============================================================


-- Query 1: Lifecycle
WITH segments AS (SELECT *, CASE WHEN tenure<=6 THEN 'New Customers' WHEN tenure<=12 THEN 'Early Stage Customers' WHEN tenure<=24 THEN 'Established Customers' WHEN tenure<=48 THEN 'Long-Term Customers' ELSE 'Loyal Customers' END AS lifecycle_segment FROM telco_customers_clean ) SELECT lifecycle_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM segments  GROUP BY lifecycle_segment  ORDER BY avg_tenure;


-- Query 2: Historical value
WITH segments AS (SELECT *, CASE WHEN TotalCharges<500 THEN 'Low Value' WHEN TotalCharges<2000 THEN 'Medium Value' WHEN TotalCharges<5000 THEN 'High Value' ELSE 'Premium Value' END AS customer_value_segment FROM telco_customers_clean ) SELECT customer_value_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure, ROUND(AVG(TotalCharges),2) AS avg_total_charges, SUM(TotalCharges) AS historical_charges, ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM segments  GROUP BY customer_value_segment  ORDER BY avg_total_charges;


-- Query 3: Historical value quintiles
WITH quintiles AS (SELECT *, NTILE(5) OVER(ORDER BY TotalCharges,customerID) AS value_quintile FROM telco_customers_clean ) SELECT value_quintile, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, MIN(TotalCharges) AS minimum_charges,MAX(TotalCharges) AS maximum_charges,ROUND(AVG(TotalCharges),2) AS avg_total_charges,ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM quintiles  GROUP BY value_quintile  ORDER BY value_quintile;


-- Query 4: Tenure and spending
WITH segments AS (SELECT *, CASE WHEN tenure<=12 AND MonthlyCharges>=70 THEN 'New High Value' WHEN tenure<=12 AND MonthlyCharges<70 THEN 'New Low Value' WHEN tenure>12 AND MonthlyCharges>=70 THEN 'Established High Value' ELSE 'Established Low Value' END AS customer_segment FROM telco_customers_clean ) SELECT customer_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,SUM(MonthlyCharges) AS monthly_subscription_value,ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM segments  GROUP BY customer_segment  ORDER BY churn_rate DESC;


-- Query 5: Loyalty
WITH segments AS (SELECT *, CASE WHEN tenure>=48 AND Contract='Two year' THEN 'Highly Established' WHEN tenure>=24 AND Contract IN ('One year','Two year') THEN 'Established Contract Customers' WHEN tenure<=12 AND Contract='Month-to-month' THEN 'Early Stage Flexible Customers' ELSE 'Other Customers' END AS loyalty_segment FROM telco_customers_clean ) SELECT loyalty_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure,ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM segments  GROUP BY loyalty_segment  ORDER BY churn_rate DESC;


-- Query 6: Priority score sample
SELECT customerID,tenure,Contract,InternetService,PaymentMethod,MonthlyCharges,churn_flag,(CASE WHEN Contract='Month-to-month' THEN 2 ELSE 0 END + CASE WHEN tenure<=12 THEN 2 ELSE 0 END + CASE WHEN InternetService='Fiber optic' THEN 1 ELSE 0 END + CASE WHEN PaymentMethod='Electronic check' THEN 1 ELSE 0 END + CASE WHEN OnlineSecurity='No' THEN 1 ELSE 0 END + CASE WHEN TechSupport='No' THEN 1 ELSE 0 END + CASE WHEN MonthlyCharges>=70 THEN 1 ELSE 0 END) AS retention_priority_score FROM telco_customers_clean ORDER BY retention_priority_score DESC,customerID LIMIT 20;


-- Query 7: Score and observed churn
WITH scoring AS (SELECT *, (CASE WHEN Contract='Month-to-month' THEN 2 ELSE 0 END + CASE WHEN tenure<=12 THEN 2 ELSE 0 END + CASE WHEN InternetService='Fiber optic' THEN 1 ELSE 0 END + CASE WHEN PaymentMethod='Electronic check' THEN 1 ELSE 0 END + CASE WHEN OnlineSecurity='No' THEN 1 ELSE 0 END + CASE WHEN TechSupport='No' THEN 1 ELSE 0 END + CASE WHEN MonthlyCharges>=70 THEN 1 ELSE 0 END) AS retention_priority_score FROM telco_customers_clean ) SELECT retention_priority_score, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM scoring  GROUP BY retention_priority_score  ORDER BY retention_priority_score;


-- Query 8: Priority categories
WITH scoring AS (SELECT *,(CASE WHEN Contract='Month-to-month' THEN 2 ELSE 0 END + CASE WHEN tenure<=12 THEN 2 ELSE 0 END + CASE WHEN InternetService='Fiber optic' THEN 1 ELSE 0 END + CASE WHEN PaymentMethod='Electronic check' THEN 1 ELSE 0 END + CASE WHEN OnlineSecurity='No' THEN 1 ELSE 0 END + CASE WHEN TechSupport='No' THEN 1 ELSE 0 END + CASE WHEN MonthlyCharges>=70 THEN 1 ELSE 0 END) AS retention_priority_score FROM telco_customers_clean), segments AS (SELECT *,CASE WHEN retention_priority_score<=2 THEN 'Low Priority' WHEN retention_priority_score<=4 THEN 'Medium Priority' WHEN retention_priority_score<=6 THEN 'High Priority' ELSE 'Critical Priority' END AS priority_category FROM scoring) SELECT priority_category, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(retention_priority_score),2) AS avg_score,ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost FROM segments  GROUP BY priority_category  ORDER BY avg_score DESC;


-- Query 9: Create customer segmentation view
CREATE OR REPLACE VIEW vw_customer_segmentation AS
SELECT s.*, CASE WHEN retention_priority_score<=2 THEN 'Low Priority' WHEN retention_priority_score<=4 THEN 'Medium Priority' WHEN retention_priority_score<=6 THEN 'High Priority' ELSE 'Critical Priority' END AS priority_category
FROM (SELECT c.*,
CASE WHEN tenure<=6 THEN 'New Customers' WHEN tenure<=12 THEN 'Early Stage Customers' WHEN tenure<=24 THEN 'Established Customers' WHEN tenure<=48 THEN 'Long-Term Customers' ELSE 'Loyal Customers' END AS lifecycle_segment,
CASE WHEN MonthlyCharges<35 THEN 'Low Value' WHEN MonthlyCharges<70 THEN 'Medium Value' WHEN MonthlyCharges<100 THEN 'High Value' ELSE 'Premium Value' END AS revenue_segment,
CASE WHEN TotalCharges<500 THEN 'Low Value' WHEN TotalCharges<2000 THEN 'Medium Value' WHEN TotalCharges<5000 THEN 'High Value' ELSE 'Premium Value' END AS historical_value_segment,
(CASE WHEN OnlineSecurity='Yes' THEN 1 ELSE 0 END + CASE WHEN OnlineBackup='Yes' THEN 1 ELSE 0 END + CASE WHEN DeviceProtection='Yes' THEN 1 ELSE 0 END + CASE WHEN TechSupport='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingTV='Yes' THEN 1 ELSE 0 END + CASE WHEN StreamingMovies='Yes' THEN 1 ELSE 0 END) AS additional_service_count,
(CASE WHEN Contract='Month-to-month' THEN 2 ELSE 0 END + CASE WHEN tenure<=12 THEN 2 ELSE 0 END + CASE WHEN InternetService='Fiber optic' THEN 1 ELSE 0 END + CASE WHEN PaymentMethod='Electronic check' THEN 1 ELSE 0 END + CASE WHEN OnlineSecurity='No' THEN 1 ELSE 0 END + CASE WHEN TechSupport='No' THEN 1 ELSE 0 END + CASE WHEN MonthlyCharges>=70 THEN 1 ELSE 0 END) AS retention_priority_score
FROM telco_customers_clean c) s;
SELECT * FROM vw_customer_segmentation LIMIT 10;
SELECT COUNT(*) AS total_rows,COUNT(DISTINCT customerID) AS unique_customers FROM vw_customer_segmentation;


-- Query 10: Active retention opportunities
SELECT priority_category,COUNT(*) AS active_customers,ROUND(AVG(retention_priority_score),2) AS avg_priority_score,ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,SUM(MonthlyCharges) AS active_monthly_subscription_value,SUM(MonthlyCharges)*12 AS annualized_subscription_value FROM vw_customer_segmentation WHERE churn_flag=0 GROUP BY priority_category ORDER BY avg_priority_score DESC;


-- ============================================================
-- 4.10 High-priority customer profiles and retention targeting
-- ============================================================


-- Query 1: High-priority active customers
SELECT customerID,tenure,Contract,InternetService,PaymentMethod,MonthlyCharges,TotalCharges,retention_priority_score,priority_category FROM vw_customer_segmentation WHERE churn_flag=0 AND priority_category IN ('High Priority','Critical Priority') ORDER BY retention_priority_score DESC,MonthlyCharges DESC,customerID;


-- Query 2: Active priority distribution
SELECT priority_category,COUNT(*) AS active_customers,ROUND(COUNT(*)*100.0/NULLIF((SELECT COUNT(*) FROM vw_customer_segmentation WHERE churn_flag=0),0),2) AS active_customer_percentage,ROUND(AVG(retention_priority_score),2) AS avg_priority_score,ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,SUM(MonthlyCharges) AS monthly_subscription_value FROM vw_customer_segmentation WHERE churn_flag=0 GROUP BY priority_category ORDER BY avg_priority_score DESC;


-- Query 3: Active revenue exposure
SELECT COUNT(*) AS high_priority_active_customers,ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,SUM(MonthlyCharges) AS monthly_revenue_exposure,SUM(MonthlyCharges)*12 AS annualized_revenue_exposure,ROUND(SUM(MonthlyCharges)*100.0/NULLIF((SELECT SUM(MonthlyCharges) FROM vw_customer_segmentation WHERE churn_flag=0),0),2) AS active_revenue_exposure_percentage FROM vw_customer_segmentation WHERE churn_flag=0 AND priority_category IN ('High Priority','Critical Priority');


-- Query 4: Priority customer characteristics
SELECT COUNT(*) AS total_priority_customers, SUM(CASE WHEN Contract='Month-to-month' THEN 1 ELSE 0 END) AS month_to_month_customers,
SUM(CASE WHEN tenure<=12 THEN 1 ELSE 0 END) AS short_tenure_customers,
SUM(CASE WHEN InternetService='Fiber optic' THEN 1 ELSE 0 END) AS fiber_optic_customers,
SUM(CASE WHEN PaymentMethod='Electronic check' THEN 1 ELSE 0 END) AS electronic_check_customers,
SUM(CASE WHEN OnlineSecurity='No' THEN 1 ELSE 0 END) AS without_online_security,
SUM(CASE WHEN TechSupport='No' THEN 1 ELSE 0 END) AS without_tech_support,
SUM(CASE WHEN MonthlyCharges>=70 THEN 1 ELSE 0 END) AS high_monthly_charges_customers FROM vw_customer_segmentation WHERE churn_flag=0 AND priority_category IN ('High Priority','Critical Priority');


-- Query 5: Top 20 retention priority customers
WITH ranked AS (SELECT customerID,tenure,Contract,InternetService,PaymentMethod,MonthlyCharges,TotalCharges,retention_priority_score,priority_category,ROW_NUMBER() OVER(ORDER BY retention_priority_score DESC,MonthlyCharges DESC,customerID) AS retention_rank FROM vw_customer_segmentation WHERE churn_flag=0 AND priority_category IN ('High Priority','Critical Priority')) SELECT * FROM ranked WHERE retention_rank<=20 ORDER BY retention_rank;


-- Query 6: Priority and revenue matrix
SELECT priority_category,revenue_segment,COUNT(*) AS active_customers,ROUND(AVG(retention_priority_score),2) AS avg_priority_score,ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,SUM(MonthlyCharges) AS monthly_subscription_value,SUM(MonthlyCharges)*12 AS annualized_subscription_value FROM vw_customer_segmentation WHERE churn_flag=0 GROUP BY priority_category,revenue_segment ORDER BY avg_priority_score DESC,monthly_subscription_value DESC;


-- Query 7: Priority versus benchmark
WITH segment AS (SELECT priority_category, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, AVG(churn_flag)*100 AS churn_rate FROM vw_customer_segmentation GROUP BY priority_category),
overall AS (SELECT AVG(churn_flag)*100 AS overall_churn_rate FROM vw_customer_segmentation)
SELECT s.priority_category, s.total_customers, s.churned_customers, ROUND(s.churn_rate,2) AS churn_rate, ROUND(o.overall_churn_rate,2) AS overall_churn_rate,
ROUND(s.churn_rate-o.overall_churn_rate,2) AS churn_rate_difference,
ROUND(s.churn_rate/NULLIF(o.overall_churn_rate,0),2) AS relative_churn_ratio
FROM segment s CROSS JOIN overall o ORDER BY s.churn_rate DESC;


-- Query 8: Assign retention recommendations
SELECT customerID,tenure,Contract,InternetService,PaymentMethod,MonthlyCharges,retention_priority_score,priority_category,CASE WHEN priority_category='Critical Priority' THEN 'Proactive Retention Outreach' WHEN tenure<=12 THEN 'Customer Onboarding Support' WHEN Contract='Month-to-month' THEN 'Offer Flexible Long-Term Plan' WHEN TechSupport='No' THEN 'Offer Technical Support' WHEN OnlineSecurity='No' THEN 'Offer Online Security' WHEN PaymentMethod='Electronic check' THEN 'Offer Automatic Payment Option' ELSE 'Regular Customer Engagement' END AS retention_recommendation FROM vw_customer_segmentation WHERE churn_flag=0 ORDER BY retention_priority_score DESC,MonthlyCharges DESC;


-- Query 9: Create retention targeting view
CREATE OR REPLACE VIEW vw_retention_targets AS SELECT s.*,CASE WHEN priority_category='Critical Priority' THEN 'Proactive Retention Outreach' WHEN tenure<=12 THEN 'Customer Onboarding Support' WHEN Contract='Month-to-month' THEN 'Offer Flexible Long-Term Plan' WHEN TechSupport='No' THEN 'Offer Technical Support' WHEN OnlineSecurity='No' THEN 'Offer Online Security' WHEN PaymentMethod='Electronic check' THEN 'Offer Automatic Payment Option' ELSE 'Regular Customer Engagement' END AS retention_recommendation FROM vw_customer_segmentation s WHERE churn_flag=0;
SELECT * FROM vw_retention_targets LIMIT 10;
SELECT COUNT(*) AS total_rows,COUNT(DISTINCT customerID) AS unique_customers,SUM(churn_flag) AS churned_customers FROM vw_retention_targets;


-- Query 10: Retention campaign opportunities
SELECT retention_recommendation,COUNT(*) AS target_customers,
SUM(CASE WHEN priority_category IN ('High Priority','Critical Priority') THEN 1 ELSE 0 END) AS high_priority_customers,
ROUND(AVG(retention_priority_score),2) AS avg_priority_score,
ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,
SUM(MonthlyCharges) AS monthly_subscription_value,
SUM(MonthlyCharges)*12 AS annualized_subscription_value
FROM vw_retention_targets GROUP BY retention_recommendation ORDER BY avg_priority_score DESC,monthly_subscription_value DESC;


-- ============================================================
-- 4.11 Historical customer value and revenue scenarios
-- ============================================================


-- Query 1: Overall historical KPIs
SELECT COUNT(*) AS total_customers,SUM(TotalCharges) AS total_historical_revenue,ROUND(AVG(TotalCharges),2) AS avg_historical_customer_value,MIN(TotalCharges) AS minimum_customer_value,MAX(TotalCharges) AS maximum_customer_value,ROUND(AVG(tenure),2) AS avg_customer_tenure,ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges FROM telco_customers_clean;


-- Query 2: Historical value by churn status
SELECT customer_status,COUNT(*) AS total_customers,ROUND(AVG(tenure),2) AS avg_tenure,ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,ROUND(AVG(TotalCharges),2) AS avg_historical_customer_value,SUM(TotalCharges) AS total_historical_revenue FROM telco_customers_clean GROUP BY customer_status ORDER BY avg_historical_customer_value DESC;


-- Query 3: Historical value by contract
SELECT Contract, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure,ROUND(AVG(TotalCharges),2) AS avg_historical_customer_value,SUM(TotalCharges) AS total_historical_revenue,ROUND(SUM(TotalCharges)*100.0/NULLIF((SELECT SUM(TotalCharges) FROM telco_customers_clean),0),2) AS revenue_contribution_percentage FROM telco_customers_clean  GROUP BY Contract  ORDER BY avg_historical_customer_value DESC;


-- Query 4: Historical value by lifecycle
SELECT lifecycle_segment, COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers, SUM(1-churn_flag) AS non_churned_customers, ROUND(AVG(churn_flag)*100,2) AS churn_rate, ROUND(AVG(tenure),2) AS avg_tenure,ROUND(AVG(TotalCharges),2) AS avg_historical_customer_value,SUM(TotalCharges) AS total_historical_revenue,SUM(MonthlyCharges) AS monthly_subscription_value FROM vw_customer_segmentation  GROUP BY lifecycle_segment  ORDER BY avg_tenure;


-- Query 5: Historical value per customer-month
SELECT customerID,customer_status,tenure,MonthlyCharges,TotalCharges,ROUND(TotalCharges/NULLIF(tenure,0),2) AS historical_monthly_value,ROUND(MonthlyCharges-TotalCharges/NULLIF(tenure,0),2) AS monthly_value_difference FROM telco_customers_clean WHERE tenure>0 ORDER BY historical_monthly_value DESC;


-- Query 6: Tenure-normalized revenue
SELECT historical_value_segment,COUNT(*) AS total_customers,ROUND(AVG(tenure),2) AS avg_tenure,ROUND(AVG(MonthlyCharges),2) AS avg_current_monthly_charges,ROUND(AVG(TotalCharges/NULLIF(tenure,0)),2) AS avg_customer_monthly_value,ROUND(SUM(TotalCharges)/NULLIF(SUM(tenure),0),2) AS weighted_monthly_value,ROUND(AVG(churn_flag)*100,2) AS churn_rate FROM vw_customer_segmentation WHERE tenure>0 GROUP BY historical_value_segment ORDER BY avg_customer_monthly_value DESC;


-- Query 7: Top 20 historical value customers
WITH ranked AS (SELECT customerID,customer_status,tenure,Contract,InternetService,MonthlyCharges,TotalCharges,historical_value_segment,priority_category,ROW_NUMBER() OVER(ORDER BY TotalCharges DESC,customerID) AS customer_value_rank FROM vw_customer_segmentation) SELECT * FROM ranked WHERE customer_value_rank<=20 ORDER BY customer_value_rank;


-- Query 8: Historical revenue concentration
WITH ranked AS (
SELECT customerID,TotalCharges, ROW_NUMBER() OVER(ORDER BY TotalCharges DESC,customerID) AS customer_rank,
COUNT(*) OVER() AS total_customers, SUM(TotalCharges) OVER() AS total_revenue,
SUM(TotalCharges) OVER(ORDER BY TotalCharges DESC,customerID ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue
FROM telco_customers_clean 
) SELECT customer_rank AS customers_required,total_customers,ROUND(customer_rank*100.0/total_customers,2) AS customer_percentage,cumulative_revenue,ROUND(cumulative_revenue*100.0/NULLIF(total_revenue,0),2) AS revenue_contribution_percentage FROM ranked WHERE total_revenue>0 AND cumulative_revenue>=total_revenue*0.8 ORDER BY customer_rank LIMIT 1;


-- Query 9: Future subscription revenue scenarios
WITH active_revenue AS (SELECT COUNT(*) AS active_customers,SUM(MonthlyCharges) AS active_monthly_revenue FROM telco_customers_clean WHERE churn_flag=0),
time_scenarios AS (SELECT 3 AS projected_months UNION ALL SELECT 6 UNION ALL SELECT 12 UNION ALL SELECT 24 UNION ALL SELECT 36)
SELECT active_customers,projected_months,active_monthly_revenue,ROUND(active_monthly_revenue*projected_months,2) AS projected_subscription_revenue
FROM active_revenue CROSS JOIN time_scenarios ORDER BY projected_months;


-- Query 10: High-value active retention opportunities
SELECT priority_category,historical_value_segment,COUNT(*) AS active_customers,ROUND(AVG(tenure),2) AS avg_tenure,ROUND(AVG(TotalCharges),2) AS avg_historical_customer_value,SUM(TotalCharges) AS total_historical_customer_value,SUM(MonthlyCharges) AS monthly_subscription_value,SUM(MonthlyCharges)*12 AS potential_12_month_revenue FROM vw_customer_segmentation WHERE churn_flag=0 AND historical_value_segment IN ('High Value','Premium Value') GROUP BY priority_category,historical_value_segment ORDER BY monthly_subscription_value DESC;


-- Query 11: Create historical customer value view
CREATE OR REPLACE VIEW vw_customer_value_analysis AS SELECT s.*,
ROUND(TotalCharges/NULLIF(tenure,0),2) AS historical_monthly_value,
ROUND(MonthlyCharges*6,2) AS potential_6_month_revenue,
ROUND(MonthlyCharges*12,2) AS potential_12_month_revenue,
ROUND(MonthlyCharges*24,2) AS potential_24_month_revenue,
DENSE_RANK() OVER(ORDER BY TotalCharges DESC) AS historical_value_rank,
NTILE(5) OVER(ORDER BY TotalCharges,customerID) AS historical_value_quintile
FROM vw_customer_segmentation s;
SELECT * FROM vw_customer_value_analysis LIMIT 10;
SELECT COUNT(*) AS total_rows,COUNT(DISTINCT customerID) AS unique_customers,SUM(historical_monthly_value IS NULL) AS missing_historical_monthly_value FROM vw_customer_value_analysis;
SELECT COUNT(*) AS total_columns FROM information_schema.columns WHERE table_schema='customer_churn_analytics' AND table_name='vw_customer_value_analysis';


-- ============================================================
-- 4.12 Final business insights and SQL summary views
-- ============================================================


-- Query 1: Create executive KPI view
CREATE OR REPLACE VIEW vw_executive_kpis AS SELECT
COUNT(*) AS total_customers, SUM(churn_flag) AS churned_customers,SUM(1-churn_flag) AS active_customers,
ROUND(AVG(churn_flag)*100,2) AS churn_rate,ROUND(AVG(1-churn_flag)*100,2) AS non_churn_rate,
ROUND(AVG(tenure),2) AS avg_customer_tenure,ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,
ROUND(SUM(MonthlyCharges),2) AS total_monthly_subscription_value,
ROUND(SUM(CASE WHEN churn_flag=0 THEN MonthlyCharges ELSE 0 END),2) AS active_monthly_revenue,
ROUND(SUM(estimated_monthly_revenue_lost),2) AS estimated_monthly_revenue_lost,ROUND(SUM(estimated_monthly_revenue_lost)*12,2) AS estimated_annualized_revenue_lost,
ROUND(SUM(estimated_monthly_revenue_lost)*100.0/NULLIF(SUM(MonthlyCharges),0),2) AS revenue_loss_percentage,
ROUND(SUM(TotalCharges),2) AS total_historical_revenue,ROUND(AVG(TotalCharges),2) AS avg_historical_customer_value
FROM telco_customers_clean;
SELECT * FROM vw_executive_kpis;


-- Query 2: Create consolidated churn characteristics view
CREATE OR REPLACE VIEW vw_churn_factor_analysis AS
SELECT 'Contract' AS factor_name,Contract AS factor_category,COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,ROUND(AVG(churn_flag)*100,2) AS churn_rate,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY Contract
UNION ALL
SELECT 'Internet Service' AS factor_name,InternetService AS factor_category,COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,ROUND(AVG(churn_flag)*100,2) AS churn_rate,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY InternetService
UNION ALL
SELECT 'Payment Method' AS factor_name,PaymentMethod AS factor_category,COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,ROUND(AVG(churn_flag)*100,2) AS churn_rate,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY PaymentMethod
UNION ALL
SELECT 'Online Security' AS factor_name,OnlineSecurity AS factor_category,COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,ROUND(AVG(churn_flag)*100,2) AS churn_rate,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY OnlineSecurity
UNION ALL
SELECT 'Tech Support' AS factor_name,TechSupport AS factor_category,COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,ROUND(AVG(churn_flag)*100,2) AS churn_rate,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY TechSupport
UNION ALL
SELECT 'Paperless Billing' AS factor_name,PaperlessBilling AS factor_category,COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,ROUND(AVG(churn_flag)*100,2) AS churn_rate,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY PaperlessBilling
UNION ALL
SELECT 'Tenure Group' AS factor_name,tenure_group AS factor_category,COUNT(*) AS total_customers,SUM(churn_flag) AS churned_customers,ROUND(AVG(churn_flag)*100,2) AS churn_rate,SUM(estimated_monthly_revenue_lost) AS estimated_monthly_revenue_lost FROM telco_customers_clean GROUP BY tenure_group;
SELECT * FROM vw_churn_factor_analysis ORDER BY churn_rate DESC;


-- Query 3: Rank characteristics
SELECT *,DENSE_RANK() OVER(ORDER BY churn_rate DESC) AS churn_rank FROM vw_churn_factor_analysis WHERE total_customers>=100 ORDER BY churn_rank;


-- Query 4: Characteristics associated with lower churn
SELECT *,ROUND((SELECT churn_rate FROM vw_executive_kpis)-churn_rate,2) AS below_benchmark_percentage_points FROM vw_churn_factor_analysis WHERE churn_rate<(SELECT churn_rate FROM vw_executive_kpis) AND total_customers>=100 ORDER BY churn_rate;


-- Query 5: Create retention campaign view
CREATE OR REPLACE VIEW vw_retention_campaign_summary AS SELECT retention_recommendation,COUNT(*) AS target_customers,
SUM(CASE WHEN priority_category IN ('High Priority','Critical Priority') THEN 1 ELSE 0 END) AS high_priority_customers,
ROUND(AVG(retention_priority_score),2) AS avg_priority_score,
ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,
SUM(MonthlyCharges) AS monthly_subscription_value,
SUM(MonthlyCharges)*12 AS annualized_subscription_value
FROM vw_retention_targets GROUP BY retention_recommendation;
SELECT * FROM vw_retention_campaign_summary ORDER BY avg_priority_score DESC,monthly_subscription_value DESC;


-- Query 6: Hypothetical retention campaign opportunity
SELECT retention_recommendation,COUNT(*) AS high_priority_customers,SUM(MonthlyCharges) AS monthly_subscription_value,ROUND(SUM(MonthlyCharges)*0.10,2) AS hypothetical_monthly_revenue_preserved,ROUND(SUM(MonthlyCharges)*0.10*12,2) AS hypothetical_annual_revenue_preserved FROM vw_retention_targets WHERE priority_category IN ('High Priority','Critical Priority') GROUP BY retention_recommendation ORDER BY hypothetical_annual_revenue_preserved DESC;


-- Query 7: Compare active customer priority groups
WITH active_segments AS (SELECT *,CASE WHEN priority_category IN ('High Priority','Critical Priority') THEN 'High Priority Group' ELSE 'Other Active Customers' END AS retention_group FROM vw_customer_segmentation WHERE churn_flag=0)
SELECT retention_group,COUNT(*) AS total_customers,ROUND(AVG(tenure),2) AS avg_tenure,
ROUND(AVG(MonthlyCharges),2) AS avg_monthly_charges,ROUND(AVG(TotalCharges),2) AS avg_historical_value,
SUM(MonthlyCharges) AS monthly_subscription_value,ROUND(SUM(MonthlyCharges)*100.0/NULLIF((SELECT SUM(MonthlyCharges) FROM active_segments),0),2) AS active_revenue_contribution
FROM active_segments GROUP BY retention_group ORDER BY monthly_subscription_value DESC;


-- Query 8: Create master analytics view
CREATE OR REPLACE VIEW vw_telco_master_analytics AS
SELECT v.*,r.retention_recommendation,CASE WHEN v.PaymentMethod IN ('Bank transfer (automatic)','Credit card (automatic)') THEN 'Automatic Payment' WHEN v.PaymentMethod IN ('Electronic check','Mailed check') THEN 'Non-Automatic Payment' ELSE 'Unknown' END AS payment_category,
CASE WHEN v.InternetService='No' THEN 'No Internet' WHEN v.additional_service_count=0 THEN 'Basic' WHEN v.additional_service_count BETWEEN 1 AND 2 THEN 'Standard' WHEN v.additional_service_count BETWEEN 3 AND 4 THEN 'Advanced' WHEN v.additional_service_count BETWEEN 5 AND 6 THEN 'Premium' ELSE 'Unknown' END AS service_bundle,
CASE WHEN v.churn_flag=0 AND v.priority_category IN ('High Priority','Critical Priority') THEN 1 ELSE 0 END AS retention_target_flag
FROM vw_customer_value_analysis v LEFT JOIN vw_retention_targets r ON v.customerID=r.customerID;
SELECT * FROM vw_telco_master_analytics LIMIT 10;
SELECT COUNT(*) AS total_rows,COUNT(DISTINCT customerID) AS unique_customers,SUM(churn_flag) AS churned_customers,SUM(1-churn_flag) AS active_customers,SUM(retention_target_flag) AS retention_targets FROM vw_telco_master_analytics;
SELECT COUNT(*) AS total_columns FROM information_schema.columns WHERE table_schema='customer_churn_analytics' AND table_name='vw_telco_master_analytics';


-- Query 9: Final integrity validation
SELECT COUNT(*) AS total_rows,COUNT(DISTINCT customerID) AS unique_customers,COUNT(*)-COUNT(DISTINCT customerID) AS duplicate_customers,
SUM(customerID IS NULL) AS missing_customer_ids,
SUM(churn_flag IS NULL OR churn_flag NOT IN (0,1)) AS invalid_churn_flags,
SUM(MonthlyCharges IS NULL OR MonthlyCharges<0) AS invalid_monthly_charges,
SUM(TotalCharges IS NULL OR TotalCharges<0) AS invalid_total_charges,
SUM(retention_priority_score IS NULL OR retention_priority_score NOT BETWEEN 0 AND 9) AS invalid_priority_scores,
SUM(additional_service_count IS NULL OR additional_service_count NOT BETWEEN 0 AND 6) AS invalid_service_counts,
SUM(churn_flag=1 AND retention_target_flag=1) AS invalid_retention_targets
FROM vw_telco_master_analytics;


-- Query 10: Verify all tables and views
SELECT TABLE_NAME,TABLE_TYPE FROM information_schema.tables WHERE TABLE_SCHEMA='customer_churn_analytics' ORDER BY TABLE_TYPE,TABLE_NAME;
