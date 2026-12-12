# 🛒 Hypermarket Customer Loyalty, Retention & Segmentation — SQL Analysis
**MySQL 8.0 | Customer Analytics | CTEs & Window Functions**

## 📌 Business Problem
A hypermarket's loyalty team wanted to understand **loyalty-point behaviour**, **active vs churned customers**, and **how customer segments differ in spend and engagement**, to support churn-prevention marketing.

**Stakeholders:** Loyalty Program Manager · CRM Lead · Marketing Team

## 📂 Dataset
| Table | Description |
|---|---|
| Customer (~2,500 rows) | Gender, first/last transaction date, total value, total orders, points earned/redeemed |
| Product | Product, merchant location (Delhi, Bangalore, Hyderabad, Gaziabad, Chennai), sub-category, cost price |
| Transactions | Order date, sale amount, sale price, quantity, promotion |

**Period:** Jan 2012 – Mar 2013
**Relationships:** `Transactions.USER_ID → Customer.Customer_ID` · `Transactions.(product_id, merchant_id) → Product.(Product_Id, Merchant_id)`
Full column details: [`Data_Dictionary.xlsx`](Data_Dictionary.xlsx)

## 🛠️ SQL Skills Demonstrated
- **Aggregations & grouping:** `AVG`, `COUNT(DISTINCT)`, conditional `SUM(CASE…)`
- **Subqueries:** comparing each customer against the overall average
- **CTEs:** breaking multi-step logic into readable blocks
- **Window functions:** `RANK()`, `LAG()`, running `SUM() OVER`, `PARTITION BY`
- **Multi-key joins:** Transactions ↔ Product on (product_id, merchant_id)
- **Date handling:** YYYYMMDD integer dates, ISO-8601 week numbers paired with year
- **Segmentation:** rule-based customer segments using `CASE`
- **Data quality:** divide-by-zero guards for ~15% rows with zero sale values

## 🔍 Business Tasks Solved
| # | Business Question | Technique |
|---|---|---|
| 1 | Average points earned per customer by gender | GROUP BY |
| 2 | Customers who redeem above the average | Subquery |
| 3 | % of customers churned (LTD before Jan 2013) | Conditional aggregation |
| 4 | Rank customers by points earned | RANK() |
| 5 | Average orders per gender, ranked | RANK() over aggregate |
| 6 | Month-over-month change in active customers | CTE + LAG() |
| 7 | Top points redeemer per merchant location | Join + PARTITION BY |
| 8 | Running total of active customers by month | SUM() OVER |
| 9 | Weekly transactions of top 5 point earners | CTE + ISO WEEK + YEAR |
| 10 | Avg customer value by segment (Loyal / Active / Inactive / Churned) | CASE segmentation |

📄 Queries: [`Set5_Customer_Loyalty_Retention.sql`](Set5_Customer_Loyalty_Retention.sql) (fully commented)
📊 Results: [`Set5_SQL_Task_Outputs.xlsx`](Set5_SQL_Task_Outputs.xlsx)

## 💻 Sample Query — Month-over-Month Active Customers
```sql
WITH monthly AS (
    SELECT YEAR(order_time) AS Yr, MONTH(order_time) AS Mo,
           COUNT(DISTINCT USER_ID) AS Active_Customers
    FROM Transactions
    GROUP BY YEAR(order_time), MONTH(order_time)
)
SELECT Yr AS Year, Mo AS Month, Active_Customers,
       LAG(Active_Customers) OVER (ORDER BY Yr, Mo) AS Prev_Month_Active,
       Active_Customers - LAG(Active_Customers) OVER (ORDER BY Yr, Mo) AS MoM_Change
FROM monthly
ORDER BY Yr, Mo;
```

## 💡 Key Insights
- **50.96%** of customers (1,274 of 2,500) are churned (no purchase in Jan–Mar 2013), so retention is the top priority.
- **Loyal** customers have about **64×** the average value of **Churned** customers (₹29,709 vs ₹467).
- **Female** customers lead engagement: they earn the most loyalty points (662.77 avg vs 452.67 for Male) and place the most orders (9.31 avg vs 5.63).
- Active customers peaked in **January 2013 (705)**, then dropped by **181** in **February 2013**, the biggest monthly fall, before recovering to 682 in March.
- Only **227 customers** redeem above the average of 61 points, so most members are passive point accumulators.
- In **Chennai**, the top redeemer has **0 points redeemed**, meaning no Chennai shopper has used loyalty points at all.

## ✅ Recommendations
1. Run a win-back campaign for the **Inactive** segment (last purchase Sep–Dec 2012) before they churn.
2. Push redemption offers to customers who earn points but rarely redeem them.
3. Recognise the top redeemer at each location to build local loyalty.

## ▶️ How to Run
> The dataset is from an assessment and is not included in this repo.
1. Create a MySQL 8.0+ database with `Customer`, `Product` and `Transactions` tables (see `Data_Dictionary.xlsx` for columns).
2. Load your data, with `order_time` as a DATE (`STR_TO_DATE(order_time, '%d-%m-%Y')` if it is DD-MM-YYYY text).
3. Run `Set5_Customer_Loyalty_Retention.sql` task by task.

## 📁 Repository Structure
```
├── README.md
├── Set5_Customer_Loyalty_Retention.sql
├── Set5_SQL_Task_Outputs.xlsx
├── Data_Dictionary.xlsx
└── data/   (Customer.csv, Product.csv, Transactions.csv)
```

## 👤 About Me
**Devender** — Aspiring Data Analyst | SQL · Python · Power BI
📧 [devenderpr73@gmail.com](mailto:devenderpr73@gmail.com) · 🔗 [LinkedIn](https://www.linkedin.com/in/devenderkumar7)
