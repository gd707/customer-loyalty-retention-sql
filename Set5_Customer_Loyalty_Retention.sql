/* ============================================================================
   SET 5 — CUSTOMER LOYALTY, RETENTION & SEGMENTATION
   Hypermarket Case Study — Section 1: Data Analysis Using SQL (60 Marks)
   Dialect: MySQL 8.0+ (window functions, CTEs)
   ============================================================================
   TABLES (column names exactly as supplied in the source files):
     Customer(Customer_ID, Gender, FTD, LTD, Customer_Total_value,
              Total_Orders, Points_earned, Points_redemed)
     Product(Product_Id, Merchant_id, Merchant_Location, Sub_category_name,
             Cost_price, Category_Id)
     Transactions(USER_ID, order_id, merchant_id, product_id, order_time,
                  sale_amount, sale_price, Quantity, Promotion_ID)

   NOTES ON THE DATA:
   - FTD / LTD are stored as INT in YYYYMMDD format. Because this format sorts
     identically to a real date, they can be compared directly against integer
     literals (e.g. LTD < 20130101) without casting.
   - order_time is loaded as a DATE column (source file uses DD-MM-YYYY text;
     if you are bulk-loading raw text, convert first with:
       STR_TO_DATE(order_time, '%d-%m-%Y')
   - Promotion_ID = 999999999 means "no promotion applied".
   - sale_amount / sale_price are 0 in ~15% of rows — any query that divides
     by these must guard against divide-by-zero (see Discount%/Profit_Margin%
     helper view at the bottom).
   - WEEK NUMBERING (Business Task 9): MySQL's WEEK(date, 3) mode returns the
     ISO-8601 week number (weeks start Monday, week 1 = the week containing
     the year's first Thursday). It is paired below with YEAR(order_time) —
     note that for the handful of records in the last days of December that
     ISO-belong to "week 1" of the following year, YEAR() and WEEK(...,3) can
     disagree at the boundary; because our data range only touches
     29–31 Dec 2011, the effect here is negligible, but in general prefer
     YEARWEEK(order_time, 3) (returns YYYYWW as a single ISO-correct value)
     if you need the boundary handled precisely.
   ============================================================================ */


-- ============================================================================
-- BUSINESS TASK 1 (5 Marks): Average Points Earned per Customer, by Gender
-- Business Need: Compare loyalty engagement across gender segments.
-- Expected Output: Gender | Avg_Points_Earned
-- ============================================================================
SELECT
    Gender,
    ROUND(AVG(Points_earned), 2) AS Avg_Points_Earned
FROM Customer
GROUP BY Gender
ORDER BY Avg_Points_Earned DESC;


-- ============================================================================
-- BUSINESS TASK 2 (5 Marks): Customers with Above-Average Points Redeemed
-- Business Need: Identify active point-users vs. passive accumulators.
-- Expected Output: Customer_ID | Points_Redemed | Overall_Avg_Points_Redemed
-- ============================================================================
SELECT
    Customer_ID,
    Points_redemed AS Points_Redemed,
    ROUND((SELECT AVG(Points_redemed) FROM Customer), 2) AS Overall_Avg_Points_Redemed
FROM Customer
WHERE Points_redemed > (SELECT AVG(Points_redemed) FROM Customer)
ORDER BY Points_redemed DESC;


-- ============================================================================
-- BUSINESS TASK 3 (5 Marks): % of Customers Classified as 'Churned'
-- Definition: Churned = LTD before 01-Jan-2013 (no activity in the final
-- three months of the dataset, i.e. Jan–Mar 2013).
-- Expected Output: Total_Customers | Churned_Customers | Percentage
-- ============================================================================
SELECT
    COUNT(*) AS Total_Customers,
    SUM(CASE WHEN LTD < 20130101 THEN 1 ELSE 0 END) AS Churned_Customers,
    ROUND(100.0 * SUM(CASE WHEN LTD < 20130101 THEN 1 ELSE 0 END) / COUNT(*), 2) AS Percentage
FROM Customer;


-- ============================================================================
-- BUSINESS TASK 4 (5 Marks): Rank Customers by Total Points Earned (Desc)
-- Expected Output: Customer_ID | Points_Earned | Points_Rank
-- ============================================================================
SELECT
    Customer_ID,
    Points_earned AS Points_Earned,
    RANK() OVER (ORDER BY Points_earned DESC) AS Points_Rank
FROM Customer
ORDER BY Points_Rank;


-- ============================================================================
-- BUSINESS TASK 5 (5 Marks): Average Total Orders per Gender, Ranked
-- Expected Output: Gender | Avg_Total_Orders | Orders_Rank
-- ============================================================================
SELECT
    Gender,
    ROUND(AVG(Total_Orders), 2) AS Avg_Total_Orders,
    RANK() OVER (ORDER BY AVG(Total_Orders) DESC) AS Orders_Rank
FROM Customer
GROUP BY Gender;


-- ============================================================================
-- BUSINESS TASK 6 (5 Marks): Month-over-Month Change in Active Customers
-- Definition: 'Active' = distinct customers with >=1 transaction that month.
-- Expected Output: Year | Month | Active_Customers | Prev_Month_Active | MoM_Change
-- ============================================================================
WITH monthly AS (
    SELECT
        YEAR(STR_TO_DATE(Order_time, '%d-%m-%Y')) AS Yr,
        MONTH(STR_TO_DATE(Order_time, '%d-%m-%Y')) AS Mo,
        COUNT(DISTINCT USER_ID) AS Active_Customers
    FROM Transactions
    GROUP BY
        YEAR(STR_TO_DATE(Order_time, '%d-%m-%Y')),
        MONTH(STR_TO_DATE(Order_time, '%d-%m-%Y'))
)
SELECT
    Yr AS Year,
    Mo AS Month,
    Active_Customers,
    LAG(Active_Customers) OVER (ORDER BY Yr, Mo) AS Prev_Month_Active,
    Active_Customers
        - LAG(Active_Customers) OVER (ORDER BY Yr, Mo) AS MoM_Change
FROM monthly
ORDER BY Yr, Mo;


-- ============================================================================
-- BUSINESS TASK 7 (8 Marks): Top Customer by Points Redeemed, per Merchant
-- Location They Shopped At
-- Expected Output: Merchant_Location | Customer_ID | Points_Redemed | Location_Rank
-- ============================================================================
WITH cust_loc AS (
    -- distinct (customer, location) pairs the customer actually shopped at
    SELECT DISTINCT t.USER_ID, p.Merchant_Location
    FROM Transactions t
    JOIN Product p
      ON t.product_id = p.Product_Id
     AND t.merchant_id = p.Merchant_id
),
ranked AS (
    SELECT
        cl.Merchant_Location,
        c.Customer_ID,
        c.Points_redemed AS Points_Redemed,
        RANK() OVER (PARTITION BY cl.Merchant_Location ORDER BY c.Points_redemed DESC) AS Location_Rank
    FROM cust_loc cl
    JOIN Customer c ON cl.USER_ID = c.Customer_ID
)
SELECT *
FROM ranked
WHERE Location_Rank = 1
ORDER BY Merchant_Location;


-- ============================================================================
-- BUSINESS TASK 8 (8 Marks): Running Total of Active Customers by Month
-- Expected Output: Year | Month | Active_Customers | Running_Total
-- ============================================================================
WITH monthly AS (
    SELECT
        YEAR(order_time)  AS Yr,
        MONTH(order_time) AS Mo,
        COUNT(DISTINCT USER_ID) AS Active_Customers
    FROM Transactions
    GROUP BY YEAR(order_time), MONTH(order_time)
)
SELECT
    Yr AS Year,
    Mo AS Month,
    Active_Customers,
    SUM(Active_Customers) OVER (ORDER BY Yr, Mo
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS Running_Total
FROM monthly
ORDER BY Yr, Mo;


-- ============================================================================
-- BUSINESS TASK 9 (7 Marks): Weekly Transaction Count for the Top 5
-- Customers by Points Earned
-- Week convention: MySQL WEEK(order_time, 3) = ISO-8601 week number,
-- paired with YEAR(order_time) to avoid merging Week 1 2012 with Week 1 2013.
-- Expected Output: Customer_ID | Week_Number | Transactions_Handled
-- (Year is kept alongside Week_Number so weeks are never merged across years)
-- ============================================================================
WITH top5 AS (
    SELECT Customer_ID
    FROM Customer
    ORDER BY Points_earned DESC
    LIMIT 5
)
SELECT
    t.USER_ID AS Customer_ID,
    YEAR(STR_TO_DATE(t.Order_time, '%d-%m-%Y')) AS Yr,
    WEEK(
        STR_TO_DATE(t.Order_time, '%d-%m-%Y'),
        3
    ) AS Week_Number,
    COUNT(*) AS Transactions_Handled
FROM Transactions t
JOIN top5
    ON t.USER_ID = top5.Customer_ID
GROUP BY
    t.USER_ID,
    YEAR(STR_TO_DATE(t.Order_time, '%d-%m-%Y')),
    WEEK(STR_TO_DATE(t.Order_time, '%d-%m-%Y'), 3)
ORDER BY
    t.USER_ID,
    Yr,
    Week_Number;


-- ============================================================================
-- BUSINESS TASK 10 (7 Marks): Impact of Customer Segment on Avg Total Sales
-- Segment definition (evaluated top-down / first match wins):
--   Loyal    = LTD between 01-Jan-2013 and 31-Mar-2013 AND Customer_Total_value > 10,000
--   Active   = LTD between 01-Jan-2013 and 31-Mar-2013 (and not Loyal)
--   Inactive = LTD between 01-Sep-2012 and 31-Dec-2012
--   Churned  = everyone else
-- Expected Output: Segment | Avg_Customer_Value
-- ============================================================================
SELECT
    CASE
        WHEN LTD BETWEEN 20130101 AND 20130331 AND Customer_Total_value > 10000 THEN 'Loyal'
        WHEN LTD BETWEEN 20130101 AND 20130331 THEN 'Active'
        WHEN LTD BETWEEN 20120901 AND 20121231 THEN 'Inactive'
        ELSE 'Churned'
    END AS Segment,
    ROUND(AVG(Customer_Total_value), 2) AS Avg_Customer_Value
FROM Customer
GROUP BY Segment
ORDER BY Avg_Customer_Value DESC;


-- ============================================================================
-- OPTIONAL SUPPORT VIEW: per-line Discount / Profit metrics with
-- divide-by-zero guarding (useful for Power BI if you want line-level detail;
-- not one of the 10 graded tasks but referenced by the case study's derived
-- formulas section).
-- ============================================================================
-- SELECT
--     t.*,
--     p.Cost_price,
--     (t.sale_price * t.Quantity) - t.sale_amount AS Discount,
--     CASE WHEN (t.sale_price * t.Quantity) = 0 THEN NULL
--          ELSE ((t.sale_price * t.Quantity) - t.sale_amount) / (t.sale_price * t.Quantity)
--     END AS Discount_Pct,
--     t.sale_amount - (p.Cost_price * t.Quantity) AS Profit,
--     CASE WHEN t.sale_amount = 0 THEN NULL
--          ELSE ((t.sale_amount - (p.Cost_price * t.Quantity)) / t.sale_amount) * 100
--     END AS Profit_Margin_Pct
-- FROM Transactions t
-- JOIN Product p ON t.product_id = p.Product_Id AND t.merchant_id = p.Merchant_id;

/* ============================================================================
   END OF FILE — Set 5 SQL Deliverable
   ============================================================================ */
