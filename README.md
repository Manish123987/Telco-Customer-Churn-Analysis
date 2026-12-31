# Telco Customer Churn, Retention & Revenue Impact Analysis

An end-to-end data analytics portfolio project that investigates customer churn, identifies high-priority customer segments, estimates subscription revenue exposure, and demonstrates machine learning classification and interactive business intelligence.

**Author:** Manish Singh Rajwal  
**Tools:** MySQL · Python · Pandas · NumPy · Matplotlib · Seaborn · Scikit-learn · Power BI · DAX

## Business objectives

- Measure the overall observed churn proportion and compare customer segments.
- Identify tenure stages, contracts, payment methods and services associated with higher churn.
- Quantify the monthly subscription value associated with customers who churned.
- Compare churn classification models and select a model using training-set cross-validation.
- Segment non-churned customers by model score and illustrate potential retention campaigns.
- Present findings through four interactive Power BI report pages.

## Dataset

Source: [IBM Telco Customer Churn dataset on Kaggle](https://www.kaggle.com/datasets/blastchar/telco-customer-churn)

The source contains 7,043 customer records and 21 columns covering demographics, tenure, service subscriptions, contracts, billing, charges and observed churn status.

**Important scope limitation:** the dataset is a customer snapshot, with tenure measured in months but no actual signup dates or longitudinal transaction histories. The project therefore analyzes observed churn by tenure rather than claiming to calculate calendar-month signup cohorts or historical monthly retention.

## Executive summary

| Metric | Result |
|---|---:|
| Unique customers | 7,043 |
| Churned customers | 1,869 |
| Non-churned customers | 5,174 |
| Observed churn proportion | 26.54% |
| Non-churned proportion | 73.46% |
| Average customer tenure | 32.37 months |
| Total monthly subscription value | 456,116.60 |
| Non-churned monthly subscription value | 316,985.75 |
| Estimated monthly churn-associated revenue | 139,130.85 |
| Estimated annualized churn-associated revenue | 1,669,570.20 |
| Churn-associated share of monthly subscription value | 30.50% |

Financial values use the dataset's original billing units. Estimated monthly loss is the sum of monthly charges for customers with observed churn. Annualization multiplies that amount by 12 under a constant-charge, no-replacement assumption; it is not a verified historical loss or financial forecast.

## Analytical workflow

1. **Data inspection and cleaning:** inspected data types, customer identifiers, missing values and categorical consistency; preserved raw data and created a cleaned SQL table. Blank total charges for zero-tenure records were treated as zero as a documented analytical assumption.
2. **SQL analysis:** developed 113 numbered business-analysis tasks and seven reusable views covering churn KPIs, customer tenure, contracts, demographics, services, payments, historical charges, revenue concentration and retention segmentation. Used CTEs, joins, conditional aggregation and window functions including ROW_NUMBER, DENSE_RANK, LAG and NTILE.
3. **Python EDA:** generated descriptive statistics, group summaries, heatmaps, comparative charts, correlations, Pareto analysis and hypothetical revenue recovery scenarios. Exported cleaned analytics data and reports for subsequent analysis.
4. **Machine learning:** compared a majority-class baseline, logistic regression (standard and balanced), decision tree and random forest. Used a stratified 80:20 split, pipeline-based imputation and encoding, five-fold stratified cross-validation, and GridSearchCV. Selected the final candidate by cross-validation ROC-AUC.
5. **Power BI:** combined customer and model-score data through customer IDs, created DAX measures, and built four report pages with slicers, conditional formatting, financial scenarios and model-level KPIs.

## Machine learning results

**Selected model: Random Forest Classifier** (as recorded in the saved model metadata).

| Held-out test metric | Result |
|---|---:|
| Accuracy | 80.41% |
| Precision (churn class) | 66.78% |
| Recall (churn class) | 52.14% |
| F1 score (churn class) | 58.56% |
| ROC-AUC | 0.8482 |
| Average precision | 0.6780 |

Training set: 5,634 records. Held-out test set: 1,409 records. The majority-class baseline is approximately 73.46% accurate but does not identify churners. The selected model improves classification performance, although recall indicates that many actual churn cases are still missed.

Features that directly encode the churn outcome were excluded from model training. Customer-level scores combine out-of-fold training predictions and held-out test predictions. Permutation importance is used for interpretation, not causal inference.

### Model score segmentation

| Score band | Customers | Observed churn proportion |
|---|---:|---:|
| Low (0% to below 25%) | 3,952 | 8.50% |
| Medium (25% to below 50%) | 1,691 | 35.25% |
| High (50% to below 75%) | 1,226 | 64.27% |
| Critical (75% to 100%) | 174 | 85.63% |

The high and critical bands contain **463 non-churned customers**, representing **35,757.05** in monthly subscription value. Proposed outreach segmentation:

| Potential campaign | Customers |
|---|---:|
| Improve customer onboarding | 286 |
| Offer optional long-term contracts | 152 |
| Proactive customer outreach | 25 |
| **Total** | **463** |

The score bands are manually defined, not calibrated risk probabilities. These are retrospective classification examples, not verified future churn forecasts or confirmed revenue losses.

## Power BI dashboard

Four interactive report pages:

| Page | Focus |
|---|---|
| Executive Churn Overview | Overall customer and churn KPIs, tenure and contract patterns |
| Customer Behavior | Service, payment and demographic comparisons, churn heatmap |
| Revenue Loss | Revenue exposure by segment, conditional-formatting matrix, what-if recovery simulator |
| ML & Retention | Test metrics, model-score bands, feature importance, retention campaigns and customer details |

### Dashboard screenshots

Save the final screenshots in the paths below to display them automatically on GitHub.

**1. Executive Churn Overview**

![Executive Churn Overview](Screenshots/PowerBI/01_executive_overview.png)

**2. Customer Behavior & Churn Drivers**

![Customer Behavior](Screenshots/PowerBI/02_customer_behavior.png)

**3. Revenue Loss & Financial Impact**

![Revenue Loss](Screenshots/PowerBI/03_revenue_impact.png)

**4. Machine Learning & Retention Opportunities**

![Machine Learning and Retention](Screenshots/PowerBI/04_ml_retention.png)

## Key business insights and recommendations

- Month-to-month contracts account for approximately 120,847.10 of estimated monthly churn-associated revenue. Test optional long-term plans while preserving customer choice.
- High-value customers account for approximately 86,016.90 of monthly churn-associated revenue. Prioritize understanding their service and pricing needs.
- Customers with 1–12 months of observed tenure account for approximately 69K of estimated monthly churn-associated revenue. Improve early-stage onboarding and support.
- Fiber optic customers account for approximately 114K of estimated monthly churn-associated subscription value. Investigate service quality, pricing and support experiences.
- Use the 463 non-churned high-score records to demonstrate how a retention team could prioritize outreach; validate any intervention prospectively.

Segments overlap and their loss figures must not be summed across dimensions. Observed associations do not prove causation. Proposed campaigns require controlled testing, cost assessment and prospective validation.

## Repository structure

The following is the recommended organization. Notebook and Power BI filenames may differ; use the files present in the corresponding folders.

```text
Telco-Customer-Churn-Analysis/
├── Dataset/
│   ├── Raw/                       # Local source data
│   ├── Cleaned/                   # Generated local analytics data
│   └── Predictions/               # Generated local model output
├── SQL/
│   ├── Telco_Database_Setup_and_Cleaning.sql
│   └── Telco_Customer_Churn_Analysis.sql
├── Python/                        # Dataset inspection and EDA notebooks
├── MachineLearning/
│   ├── MLChurnPrediction.ipynb
│   └── Models/                    # Generated model and metadata
├── PowerBI/                       # PBIX report
├── Reports/
│   └── MachineLearning/
├── Screenshots/
│   ├── Python/
│   ├── MachineLearning/
│   └── PowerBI/
├── requirements.txt
├── .gitignore
└── README.md
```

## Reproduce locally

1. Download the source CSV from Kaggle, subject to its applicable terms, into `Dataset/Raw/`.
2. Create a Python environment and install the dependencies listed in `requirements.txt` (or install pandas, numpy, matplotlib, seaborn, sqlalchemy, pymysql, scikit-learn, scipy, joblib and jupyter).
3. Open MySQL and review the setup script. Create a fresh database and raw table, import the CSV, then run validation and cleaning. Do not rerun setup against an existing populated database without reviewing its statements.
4. Execute the SQL business analysis script to create the analytics views and reproduce the reports.
5. Run the EDA notebook, using the local project path and entering MySQL credentials securely at runtime.
6. Run the machine learning notebook to reproduce the model comparison, test evaluation and prediction exports.
7. Open the Power BI report and update its local CSV source paths, if necessary. Refresh the model and test report interactions.

Exact results may differ with library versions, data changes or model settings. Keep credentials out of code, notebook outputs and version control. Only load serialized model files from trusted sources.

## Data and sharing notes

The dataset is attributed to its original source. Verify redistribution permissions before committing raw records, cleaned customer-level data, predictions or PBIX files containing imported records. The project can be shared using code, aggregate reports, redacted screenshots and source-download instructions instead. This portfolio is an educational analysis, not an operational churn prediction or financial forecasting system.
