
-- =====================================================
--          BANK CUSTOMER CHURN ANALYSIS
--                 OBJECTIVE QUESTIONS
-- =====================================================



-- Q1. What is the distribution of account balances
-- across different regions?


SELECT
    g.GeographyLocation,
    COUNT(*)                  AS Customers,
    ROUND(MIN(b.Balance), 2)  AS Min_Balance,
    ROUND(AVG(b.Balance), 2)  AS Avg_Balance,
    ROUND(MAX(b.Balance), 2)  AS Max_Balance,
    ROUND(SUM(b.Balance), 2)  AS Total_Balance
FROM Bank_Churn b
JOIN Customer_Info ci ON b.CustomerId  = ci.CustomerId
JOIN Geography g      ON ci.GeographyID = g.GeographyID
GROUP BY g.GeographyLocation
ORDER BY Total_Balance DESC;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q2. Identify the top 5 customers with the highest
-- Estimated Salary in the last quarter of the year.


SELECT
    CustomerId,
    EstimatedSalary
FROM Customer_Info
WHERE quarter = 4
ORDER BY EstimatedSalary DESC
LIMIT 5;
-- ---------------------------------------------------------------------------------------------------------------------


-- Q3. Calculate the average number of products used
-- by customers who have a credit card.

SELECT ROUND(AVG(NumOfProducts), 2) AS Avg_Num_Of_Products
FROM Bank_Churn
WHERE HasCrCard = 1;


-- ---------------------------------------------------------------------------------------------------------------------


-- Q4. Determine the churn rate by gender for the
-- most recent year in the dataset.

SELECT
    g.GenderCategory,
    ROUND(
        SUM(CASE WHEN b.Exited = 1 THEN 1 ELSE 0 END)
        / COUNT(b.CustomerId) * 100,
        2
    ) AS churn_rate
FROM Bank_Churn b
JOIN Customer_Info c
    ON b.CustomerId = c.CustomerId
JOIN Gender g
    ON g.GenderID = c.GenderID
WHERE c.year = (
    SELECT MAX(year)
    FROM Customer_Info
)
GROUP BY g.GenderCategory;


-- ---------------------------------------------------------------------------------------------------------------------


-- Q5. Compare the average credit score of customers
-- who have exited and those who remain.

SELECT
    CASE
        WHEN Exited = 1 THEN 'Exited'
        ELSE 'Retained'
    END AS Customer_Status,
    ROUND(AVG(CreditScore), 2) AS Avg_Credit_Score
FROM Bank_Churn
GROUP BY Customer_Status;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q6. Which gender has a higher average estimated salary,
-- and how does it relate to the number of active accounts?

SELECT
    g.GenderCategory,
    ROUND(AVG(c.EstimatedSalary), 2) AS Avg_Estimated_Salary,
    COUNT(CASE WHEN b.IsActiveMember = 1 THEN 1 END) AS Active_Accounts
FROM Customer_Info c
JOIN Gender g
    ON c.GenderID = g.GenderID
JOIN Bank_Churn b
    ON c.CustomerId = b.CustomerId
GROUP BY g.GenderCategory
ORDER BY Avg_Estimated_Salary DESC;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q7. Segment the customers based on their credit score
-- and identify the segment with the highest exit rate.

SELECT
    CASE
        WHEN CreditScore < 580 THEN 'Poor'
        WHEN CreditScore < 670 THEN 'Fair'
        WHEN CreditScore < 740 THEN 'Good'
        WHEN CreditScore < 800 THEN 'Very Good'
        ELSE 'Excellent'
    END AS Credit_Score_Segment,
    COUNT(*)                     AS Total_Customers,
    SUM(Exited)                  AS Exited_Customers,
    ROUND(AVG(Exited) * 100, 2)  AS Exit_Rate
FROM Bank_Churn
GROUP BY Credit_Score_Segment
ORDER BY Exit_Rate DESC;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q8. Find out which geographic region has the highest
-- number of active customers with a tenure greater than 5 years.

WITH Region_Counts AS (
    SELECT
        g.GeographyLocation,
        COUNT(*) AS Active_Customers,
        RANK() OVER (ORDER BY COUNT(*) DESC) AS rnk
    FROM Bank_Churn b
    JOIN Customer_Info ci ON b.CustomerId  = ci.CustomerId
    JOIN Geography g      ON ci.GeographyID = g.GeographyID
    WHERE b.IsActiveMember = 1
      AND b.Tenure > 5
    GROUP BY g.GeographyLocation
)
SELECT GeographyLocation, Active_Customers
FROM Region_Counts
WHERE rnk = 1;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q9. What is the impact of having a credit card on
-- customer churn, based on the available data?

SELECT
    CASE WHEN HasCrCard = 1 THEN 'Credit Card Holder'
         ELSE 'Non Credit Card Holder' END AS Credit_Card_Status,
    COUNT(*)                     AS Total_Customers,
    SUM(Exited)                  AS Exited_Customers,
    ROUND(AVG(Exited) * 100, 2)  AS Churn_Rate
FROM Bank_Churn
GROUP BY HasCrCard
ORDER BY Churn_Rate DESC;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q10. For customers who have exited, what is the most
-- common number of products they have used?

WITH Product_Counts AS (
    SELECT
        NumOfProducts,
        COUNT(*) AS Customer_Count,
        RANK() OVER (ORDER BY COUNT(*) DESC) AS rnk
    FROM Bank_Churn
    WHERE Exited = 1
    GROUP BY NumOfProducts
)
SELECT NumOfProducts, Customer_Count
FROM Product_Counts
WHERE rnk = 1;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q11. Examine the trend of customers joining over time
-- and identify any seasonal patterns (yearly or monthly).
-- Prepare the data through SQL and then visualize it.

SELECT
    YEAR AS Joining_Year,
    COUNT(CustomerId) AS Total_Customers
FROM Customer_Info
GROUP BY YEAR
ORDER BY Joining_Year;

SELECT
    year AS Joining_Year,
    month AS Joining_Month,
    ELT(month,
        'January', 'February', 'March', 'April',
        'May', 'June', 'July', 'August',
        'September', 'October', 'November', 'December'
    ) AS Month_Name,
    COUNT(CustomerId) AS Total_Customers
FROM Customer_Info
GROUP BY year, month
ORDER BY year, month;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q12. Analyze the relationship between the number of
-- products and the account balance for customers who have exited.

SELECT
    NumOfProducts,
    COUNT(CustomerId) AS Total_Customers,
    ROUND(AVG(Balance), 2) AS Average_Account_Balance,
    ROUND(SUM(Balance), 2) AS Total_Account_Balance
FROM Bank_Churn
WHERE Exited = 1
GROUP BY NumOfProducts
ORDER BY NumOfProducts;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q13. Identify any potential outliers in terms of balance
-- among customers who have remained with the bank.

WITH RankedBalances AS (
    SELECT
        CustomerId,
        Balance,
        ROW_NUMBER() OVER (ORDER BY Balance) AS rn,
        COUNT(*) OVER () AS total_rows
    FROM Bank_Churn
    WHERE Exited = 0
),
Quartiles AS (
    SELECT
        MAX(CASE
            WHEN rn = CEIL(total_rows * 0.25)
            THEN Balance
        END) AS Q1,
        MAX(CASE
            WHEN rn = CEIL(total_rows * 0.75)
            THEN Balance
        END) AS Q3
    FROM RankedBalances
)
SELECT
    rb.CustomerId,
    rb.Balance
FROM RankedBalances rb
CROSS JOIN Quartiles q
WHERE rb.Balance < q.Q1 - 1.5 * (q.Q3 - q.Q1)
   OR rb.Balance > q.Q3 + 1.5 * (q.Q3 - q.Q1)
ORDER BY rb.Balance DESC;

-- The Interquartile Range (IQR) method with a 1.5 multiplier was used to identify potential
-- outliers in the account balances of retained customers.

-- Metric						Result
-- Total retained customers		7,963
-- Q1							0
-- Q3							1,26,428.38
-- IQR							1,26,428.38
-- Lower boundary				-1,89,642.57
-- Upper boundary				3,16,070.95
-- Minimum balance				0
-- Maximum balance				2,21,532.80
-- Outliers detected			0

-- Finding: No potential balance outliers were detected among retained customers. 
-- All account balances fall within the calculated IQR boundaries.


-- ---------------------------------------------------------------------------------------------------------------------

-- Q14. How many different tables are given in the dataset?
-- Out of these tables, which table only consists of
-- categorical variables?

SHOW TABLES;


-- 1. Gender – GenderID, GenderCategory
-- 2. Geography – GeographyID, GeographyLocation
-- 3. ActiveCustomer – ActiveID, ActiveCategory
-- 4. CreditCard – CreditID, Category
-- 5. ExitCustomer – ExitID, ExitCategory

-- The remaining 2 tables also contain categorical variables,
-- but they have numerical and date columns as well:

-- 6. Bank_Churn – HasCrCard, IsActiveMember, Exited,
--    Tenure Group, Credit Score Status

-- 7. CustomerInfo – Surname, GenderID, GeographyID,
--    Salary Bucket, Age bucket, Joining Month

-- Conclusion:
-- The dataset contains 7 tables. Out of these, 5 tables
-- contain only categorical variables and act as lookup tables.
-- The remaining 2 tables, Bank_Churn and CustomerInfo,
-- contain both categorical and other types of variables.

-- ---------------------------------------------------------------------------------------------------------------------


-- Q15. Find out the gender-wise average income of males
-- and females in each geography ID.
-- Also rank the gender according to the average value.

WITH GenderIncome AS (
    SELECT
        ci.GeographyID,
        g.GenderCategory,
        ROUND(AVG(ci.EstimatedSalary), 2) AS Average_Income
    FROM Customer_Info ci
    JOIN Gender g
        ON ci.GenderID = g.GenderID
    GROUP BY
        ci.GeographyID,
        g.GenderCategory
)

SELECT
    GeographyID,
    GenderCategory,
    Average_Income,
    DENSE_RANK() OVER (
        PARTITION BY GeographyID
        ORDER BY Average_Income DESC
    ) AS Gender_Rank
FROM GenderIncome
ORDER BY GeographyID, Gender_Rank;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q16. Find out the average tenure of people who have
-- exited in each age bracket (18-30, 30-50, 50+).

SELECT
    CASE
        WHEN ci.Age >= 18 AND ci.Age < 30 THEN '18-30'
        WHEN ci.Age >= 30 AND ci.Age < 50 THEN '30-50'
        WHEN ci.Age >= 50 THEN '50+'
    END AS Age_Bracket,

    ROUND(AVG(b.Tenure), 2) AS Average_Tenure

FROM Bank_Churn b
JOIN Customer_Info ci
    ON b.CustomerId = ci.CustomerId

WHERE b.Exited = 1
  AND ci.Age >= 18

GROUP BY Age_Bracket
ORDER BY
    CASE Age_Bracket
        WHEN '18-30' THEN 1
        WHEN '30-50' THEN 2
        WHEN '50+' THEN 3
    END;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q17. Is there any direct correlation between salary
-- and the balance of customers?
-- Is it different for people who have exited or not?


SELECT
    CASE
        WHEN GROUPING(b.Exited) = 1 THEN 'Overall'
        WHEN b.Exited = 1           THEN 'Exited'
        ELSE 'Retained'
    END AS Customer_Status,
    ROUND(
        (COUNT(*) * SUM(ci.EstimatedSalary * b.Balance)
         - SUM(ci.EstimatedSalary) * SUM(b.Balance))
        / NULLIF(SQRT(
            (COUNT(*) * SUM(ci.EstimatedSalary * ci.EstimatedSalary)
             - POW(SUM(ci.EstimatedSalary), 2))
          * (COUNT(*) * SUM(b.Balance * b.Balance)
             - POW(SUM(b.Balance), 2))
        ), 0),
    4) AS Correlation
FROM Bank_Churn b
JOIN Customer_Info ci ON b.CustomerId = ci.CustomerId
WHERE ci.EstimatedSalary IS NOT NULL
  AND b.Balance IS NOT NULL
GROUP BY b.Exited WITH ROLLUP;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q18. Is there any correlation between the salary
-- and the credit score of customers?


SELECT
    ROUND(
        (
            COUNT(*) * SUM(ci.EstimatedSalary * b.CreditScore)
            - SUM(ci.EstimatedSalary) * SUM(b.CreditScore)
        )
        /
        NULLIF(
            SQRT(
                (
                    COUNT(*) * SUM(ci.EstimatedSalary * ci.EstimatedSalary)
                    - POW(SUM(ci.EstimatedSalary), 2)
                )
                *
                (
                    COUNT(*) * SUM(b.CreditScore * b.CreditScore)
                    - POW(SUM(b.CreditScore), 2)
                )
            ),
            0
        ),
        4
    ) AS Salary_CreditScore_Correlation

FROM Bank_Churn b
JOIN Customer_Info ci
    ON b.CustomerId = ci.CustomerId
WHERE ci.EstimatedSalary IS NOT NULL
  AND b.CreditScore IS NOT NULL;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q19. Rank each bucket of credit score according to
-- the number of customers who have churned the bank.


WITH Bucket_Churn AS (
    SELECT
        CASE
            WHEN CreditScore < 580 THEN 'Poor'
            WHEN CreditScore < 670 THEN 'Fair'
            WHEN CreditScore < 740 THEN 'Good'
            WHEN CreditScore < 800 THEN 'Very Good'
            ELSE 'Excellent'
        END AS Credit_Score_Bucket,
        COUNT(*) AS Churned_Customers
    FROM Bank_Churn
    WHERE Exited = 1
    GROUP BY Credit_Score_Bucket
)
SELECT
    Credit_Score_Bucket,
    Churned_Customers,
    DENSE_RANK() OVER (ORDER BY Churned_Customers DESC) AS Bucket_Rank
FROM Bucket_Churn
ORDER BY Bucket_Rank;


-- ---------------------------------------------------------------------------------------------------------------------


-- Q20. According to the age buckets, find the number
-- of customers who have a credit card.
-- Also retrieve those buckets that have fewer than
-- the average number of credit cards per bucket.


WITH AgeBucketCards AS (
    SELECT
        CASE
            WHEN ci.Age >= 18 AND ci.Age < 30 THEN '18-30'
            WHEN ci.Age >= 30 AND ci.Age < 50 THEN '30-50'
            WHEN ci.Age >= 50 THEN '50+'
        END AS Age_Bucket,

        COUNT(*) AS Credit_Card_Customers

    FROM Customer_Info ci
    JOIN Bank_Churn b
        ON ci.CustomerId = b.CustomerId

    WHERE b.HasCrCard = 1
      AND ci.Age >= 18

    GROUP BY Age_Bucket
)

SELECT
    Age_Bucket,
    Credit_Card_Customers
FROM AgeBucketCards
WHERE Credit_Card_Customers < (
    SELECT AVG(Credit_Card_Customers)
    FROM AgeBucketCards
)
ORDER BY Credit_Card_Customers;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q21. Rank the locations according to the number of
-- people who have churned the bank and the average
-- balance of the customers.


WITH Location_Analysis AS (
    SELECT
        g.GeographyLocation AS Location,

        COUNT(*) AS Churned_Customers,

        ROUND(AVG(b.Balance), 2) AS Average_Balance

    FROM Bank_Churn b
    JOIN Customer_Info ci
        ON b.CustomerId = ci.CustomerId
    JOIN Geography g
        ON ci.GeographyID = g.GeographyID

    WHERE b.Exited = 1

    GROUP BY g.GeographyLocation
)

SELECT
    Location,
    Churned_Customers,
    Average_Balance,

    DENSE_RANK() OVER (
        ORDER BY Churned_Customers DESC
    ) AS Churn_Rank,

    DENSE_RANK() OVER (
        ORDER BY Average_Balance DESC
    ) AS Balance_Rank

FROM Location_Analysis
ORDER BY Churn_Rank;


-- ---------------------------------------------------------------------------------------------------------------------


-- Q22. Create a column where CustomerID and Surname
-- are combined in the format CustomerID_Surname.


SELECT
    CustomerId,
    Surname,
    CONCAT(CustomerId, '_', Surname) AS CustomerID_Surname
FROM Customer_Info;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q23. Without using JOIN, retrieve ExitCategory from
-- the ExitCustomers table for the Bank_Churn table.


SELECT
    CustomerId,
    Exited,
    (SELECT ExitCategory
     FROM ExitCustomer ec
     WHERE ec.ExitID = bc.Exited
    ) AS ExitCategory
FROM Bank_Churn bc;

-- ---------------------------------------------------------------------------------------------------------------------


-- Q24. Were there any missing values in the data?
-- Which tool did you use to replace them?
-- What are the different ways to handle missing values?
-- (Document the explanation separately.)


-- Check missing values in Bank_Churn
SELECT
    COUNT(*)                        AS Total_Rows,
    SUM(CustomerId IS NULL)         AS Missing_CustomerId,
    SUM(CreditScore IS NULL)        AS Missing_CreditScore,
    SUM(Tenure IS NULL)             AS Missing_Tenure,
    SUM(Balance IS NULL)            AS Missing_Balance,
    SUM(NumOfProducts IS NULL)      AS Missing_NumOfProducts,
    SUM(HasCrCard IS NULL)          AS Missing_HasCrCard,
    SUM(IsActiveMember IS NULL)     AS Missing_IsActiveMember,
    SUM(Exited IS NULL)             AS Missing_Exited
FROM Bank_Churn;

-- Check missing values in Customer_Info
SELECT
    COUNT(*)                        AS Total_Rows,
    SUM(CustomerId IS NULL)         AS Missing_CustomerId,
    SUM(Surname IS NULL)            AS Missing_Surname,
    SUM(Age IS NULL)                AS Missing_Age,
    SUM(GenderID IS NULL)           AS Missing_GenderID,
    SUM(EstimatedSalary IS NULL)    AS Missing_EstimatedSalary,
    SUM(GeographyID IS NULL)        AS Missing_GeographyID,
    SUM(Bank_DOJ IS NULL)           AS Missing_Bank_DOJ
FROM Customer_Info;


-- 1. Were there any missing values?
--    FILL IN AFTER RUNNING THE QUERIES ABOVE, for example:
--    "No. All Missing_* counts were 0 in both tables."  OR
--    "Yes. Missing_<column> = <n> out of <total> rows."
--
-- 2. Which tool was used to handle them?
--    FILL IN WITH WHAT YOU ACTUALLY USED (e.g. Power BI Power Query
--    Editor, Excel, or SQL UPDATE). If nothing needed replacing,
--    say so.
--
-- 3. Different ways to handle missing values:
--    a) Remove rows: when the row cannot be used for analysis.
--    b) Replace with mean: numeric data without outliers.
--    c) Replace with median: numeric data that is skewed or has outliers.
--    d) Replace with mode: categorical data.
--    e) Replace with zero/default: only when zero is meaningful.
--    f) Forward fill: time-series, copy the previous value.
--    g) Backward fill: time-series, copy the next value.
--    h) Keep as NULL/Unknown: when imputing would add wrong assumptions.
--
-- Conclusion: The method depends on the column type and how much
-- data is missing.
-- ---------------------------------------------------------------------------------------------------------------------


-- Q25. Get the customer IDs, their last name, and
-- whether they are active or not for customers whose
-- surname ends with "on".


SELECT
    ci.CustomerId,
    ci.Surname,
    CASE
        WHEN b.IsActiveMember = 1 THEN 'Active'
        ELSE 'Inactive'
    END AS Customer_Status
FROM Customer_Info ci
JOIN Bank_Churn b
    ON ci.CustomerId = b.CustomerId
WHERE ci.Surname LIKE '%on';

-- ---------------------------------------------------------------------------------------------------------------------


-- Q26. Can you observe any data discrepancy in the
-- Customer's data?
-- Hint: It is present in IsActiveMember and Exited columns.
-- The Exited column is absolutely correct and accurate.

SELECT
    CustomerId,
    IsActiveMember,
    Exited,
    'Exited but marked as Active' AS Data_Discrepancy
FROM Bank_Churn
WHERE Exited = 1
  AND IsActiveMember = 1;

-- Count of affected rows
SELECT COUNT(*) AS Discrepancy_Count
FROM Bank_Churn
WHERE Exited = 1
  AND IsActiveMember = 1;

-- ---------------------------------------------------------------------------------------------------------------------


-- =====================================================
--          SUBJECTIVE QUESTIONS
-- =====================================================

-- S1. Customer Behavior Analysis:
-- What patterns can be observed in the spending habits
-- of long-term customers compared to new customers,
-- and what might these patterns suggest about loyalty?


-- S2. Product Affinity Study:
-- Which bank products or services are most commonly
-- used together, and how might this influence cross-selling?


-- S3. Geographic Market Trends:
-- How do economic indicators in different geographic
-- regions correlate with active accounts and churn rates?


-- S4. Risk Management Assessment:
-- Which demographic segments appear to pose the
-- highest financial risk to the bank, and why?


-- S5. Customer Tenure Value Forecast:
-- How would you model and predict the lifetime tenure
-- value of different customer segments?


-- S6. Marketing Campaign Effectiveness:
-- How could you assess the impact of marketing campaigns
-- on retention and acquisition?
-- What additional information would you need?


-- S7. Customer Exit Reasons Exploration:
-- Can you identify common characteristics or trends
-- among customers who have exited?


-- S8. Predictive Factors:
-- Are Tenure, NumOfProducts, IsActiveMember and
-- EstimatedSalary important for predicting churn?


-- S9. Customer Segmentation:
-- Utilize SQL queries to segment customers based on
-- demographics and account details.


SELECT
    CASE
        WHEN ci.Age < 30 THEN '18-30'
        WHEN ci.Age < 50 THEN '30-50'
        ELSE '50+'
    END AS Age_Bucket,
    g.GenderCategory,
    geo.GeographyLocation,
    COUNT(*)                       AS Customers,
    ROUND(AVG(b.Balance), 2)       AS Avg_Balance,
    ROUND(AVG(ci.EstimatedSalary), 2) AS Avg_Salary,
    ROUND(AVG(b.NumOfProducts), 2) AS Avg_Products,
    ROUND(AVG(b.Exited) * 100, 2)  AS Churn_Rate
FROM Bank_Churn b
JOIN Customer_Info ci ON b.CustomerId   = ci.CustomerId
JOIN Gender g         ON ci.GenderID    = g.GenderID
JOIN Geography geo    ON ci.GeographyID = geo.GeographyID
WHERE ci.Age >= 18
GROUP BY Age_Bucket, g.GenderCategory, geo.GeographyLocation
ORDER BY Churn_Rate DESC;



-- S10. Conditional Formatting and Rewards:
-- How can we highlight customers at risk of churn
-- and evaluate the impact of credit card rewards
-- on customer retention?


-- S11. Churn Rate and Retention Strategies:
-- What is the current churn rate per year and overall?
-- Suggest insights and strategies to decrease churn.

SELECT
    CASE WHEN GROUPING(ci.year) = 1 THEN 'Overall'
         ELSE CAST(ci.year AS CHAR) END AS Joining_Year,
    COUNT(*)                       AS Total_Customers,
    SUM(b.Exited)                  AS Exited_Customers,
    ROUND(AVG(b.Exited) * 100, 2)  AS Churn_Rate
FROM Bank_Churn b
JOIN Customer_Info ci ON b.CustomerId = ci.CustomerId
GROUP BY ci.year WITH ROLLUP;

-- Strategies: write your insights here (e.g. target inactive members,
-- customers with 3-4 products, and the highest-churn age/geography
-- segments found in S9).


-- S12. Dashboard Development:
-- Create a dashboard incorporating KPIs and
-- visualization-related metrics.
-- Use slicers for interactive selection.


-- S13. Problem-Solving Approach:
-- How would you approach this problem if the objective
-- and subjective questions were not provided?


-- S14. Column Renaming:
-- In Bank_Churn, modify HasCrCard to Has_creditcard.


-- =====================================================
--               END OF SUBJECTIVE QUESTIONS
-- =====================================================
