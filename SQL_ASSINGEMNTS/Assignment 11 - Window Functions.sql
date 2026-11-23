-- ============================================================
--  ASSIGNMENT 11 — Window Functions
--  Database : BikeStores
--  Topics   : OVER(), PARTITION BY, ROW_NUMBER, RANK,
--             DENSE_RANK, LAG, LEAD, running totals,
--             window functions with CTEs
-- ============================================================


-- ============================================================
--  Question 1 — Aggregate as a Window Function
--  a) Return product_name, list_price and the overall average
--     list_price of all products as a column named overall_avg
--     (use AVG with an empty OVER()).
--  b) Extend the query to add price_difference, i.e. each
--     product's list_price minus overall_avg.
--  c) Explain in a comment how this differs from using
--     GROUP BY with AVG.
-- ============================================================

-- Part a:
SELECT 
	product_name,
	list_price,
	AVG(list_price)OVER() AS  overall_avg
FROM production.products;

-- Part b:
SELECT 
	product_name,
	list_price,
	AVG(list_price)OVER() AS  overall_avg,
	list_price - AVG(list_price) OVER() AS price_difference
FROM production.products;

-- Part c (answer as a comment):
-- GROUP BY: combines rows into groups and returns one row for each group.
-- OVER(): calculates the average of all products but keeps every product row separate.

-- ============================================================
--  Question 2 — PARTITION BY
--  a) Return product_name, category_id, list_price and the
--     average list_price of that product's category as
--     category_avg_price (rounded to 2 decimals).
--  b) Return product_name, brand_id, list_price and the
--     MAX list_price within the brand as brand_max_price.
--  c) Return order_id, item_id, product_id, quantity and the
--     total quantity of the whole order as order_total_qty
--     (from sales.order_items).
-- ============================================================

-- Part a:
SELECT
	product_name,
	category_id, 
	list_price,
	CONVERT(DEC(10, 2), AVG(list_price) OVER(PARTITION BY category_id)) AS category_avg_price
FROM production.products

-- Part b:
SELECT
	product_name,
	brand_id, 
	list_price,
	MAX(list_price) OVER(PARTITION BY brand_id) AS brand_max_price
FROM production.products

-- Part c:
SELECT
	order_id,
	item_id, 
	product_id,
	quantity,
	SUM(quantity) OVER(PARTITION BY order_id) AS order_total_qty
FROM sales.order_items

-- ============================================================
--  Question 3 — ROW_NUMBER
--  a) Assign a sequential number to every customer ordered by
--     last_name, then first_name. Show row_num, first_name,
--     last_name and city.
--  b) Restart the numbering for each city (PARTITION BY city),
--     ordered by first_name.
--  c) For each category_id, number the products from the most
--     expensive to the cheapest. Show category_id,
--     product_name, list_price and row_num.
-- ============================================================

-- Part a:
SELECT
	ROW_NUMBER() OVER(ORDER BY last_name, first_name) AS row_num,
	last_name,
	first_name,
	city
FROM sales.customers

-- Part b:
SELECT
	ROW_NUMBER() OVER(PARTITION BY city
						ORDER BY last_name, first_name) AS row_num,
	last_name,
	first_name,
	city
FROM sales.customers

-- Part c:
SELECT 
	ROW_NUMBER() OVER(PARTITION BY category_id
						ORDER BY list_price DESC) AS row_num,
	category_id,
	product_name,
	list_price
FROM production.products

-- ============================================================
--  Question 4 — Top N per Group
--  a) Return the 3 most expensive products of EACH category.
--     Show category_id, product_name, list_price.
--     Hint: use ROW_NUMBER inside a CTE or derived table, then
--     filter on it in the outer query (window functions cannot
--     be used directly in WHERE).
--  b) Return the most recent order of EACH customer.
--     Show customer_id, order_id and order_date.
-- ============================================================

-- Part a:
with cte_product_rank AS
(
	SELECT
		category_id,
		product_name,
		list_price,
		ROW_NUMBER() OVER(PARTITION BY category_id
							ORDER BY list_price DESC
		) AS roww_num
	FROM production.products
)
SELECT * FROM cte_product_rank
WHERE roww_num <= 3;

-- Part b:
SELECT 
	customer_id,
	order_id,
	order_date,
	ROW_NUMBER() OVER(PARTITION BY customer_id
						ORDER BY  order_date desc) AS row_num
FROM sales.orders


-- ============================================================
--  Question 5 — RANK vs DENSE_RANK
--  a) Rank all products by list_price (highest first) using
--     both RANK() and DENSE_RANK() in the same query. Show
--     product_name, list_price, price_rank and dense_price_rank.
--  b) Do the same ranking, but restart it inside each brand_id
--     (PARTITION BY brand_id).
--  c) Explain in a comment what happens to the numbers after
--     a tie with RANK and with DENSE_RANK. Point to a row from
--     your own result as an example.
-- ============================================================

-- Part a:
SELECT 
	RANK() OVER(ORDER BY list_price DESC) AS price_rank,
	DENSE_RANK() OVER(ORDER BY list_price DESC) AS dense_price_rank,
	product_name,
	list_price
FROM production.products

-- Part b.
SELECT 
	RANK() OVER(PARTITION BY brand_id 
					ORDER BY list_price DESC) AS price_rank,
	DENSE_RANK() OVER(PARTITION BY brand_id
					ORDER BY list_price DESC) AS dense_price_rank,
	product_name,
	list_price
FROM production.products

-- Part c (answer as a comment):
-- RANK() skips the next rank number after a tie.
-- DENSE_RANK() does not skip any rank number after a tie.
-- Example:
-- If two products have rank 1, the next product gets:
-- RANK() = 3 ,DENSE_RANK() = 2


-- ============================================================
--  Question 6 — Ranking with Aggregates
--  Calculate the total revenue of each customer
--  (SUM(quantity * list_price * (1 - discount))) and rank the
--  customers from the highest spender to the lowest using
--  DENSE_RANK. Show customer_id, total_spent and spend_rank.
--  Hint: aggregate in a CTE first, then apply the window
--  function in the next step.
-- ============================================================

-- Write your query below:
with cte_customer_revenue AS
(
	SELECT 
		o.customer_id,
		 SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_spent
	FROM sales.orders o
	INNER JOIN sales.order_items oi
	ON oi.order_id = o.order_id
	GROUP BY o.customer_id
)
SELECT
	customer_id,
	total_spent,
	DENSE_RANK() OVER(ORDER BY total_spent DESC) AS  spend_rank
FROM cte_customer_revenue;

-- ============================================================
--  Question 7 — LAG
--  For the brand 'Electra' in the year 2018, calculate the net
--  sales per month (SUM(quantity * list_price * (1 - discount))).
--  Then use LAG to show:
--    month, net_sales, previous_month_sales and the percentage
--    change versus the previous month.
--  Hint: a CTE for the monthly sales, a second step for LAG.
-- ============================================================

-- Write your query below:
with cte_monthly_sales AS
(
	SELECT 
		b.brand_name,
		MONTH(o.order_date) AS month,
		SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS net_sales
	FROM sales.orders o
	INNER JOIN sales.order_items oi
	ON o.order_id = oi.order_id
	INNER JOIN production.products p
	ON oi.product_id = p.product_id
	INNER JOIN production.brands b
	ON p.brand_id = b.brand_id
	WHERE b.brand_name = 'Electra' AND YEAR(o.order_date) = 2018
	GROUP BY b.brand_name, MONTH(o.order_date)
),
cte_previous_sales AS
(	SELECT 
		brand_name,
		month,
		net_sales,
		LAG(net_sales,1) OVER(ORDER BY month) AS previous_month_sales
	FROM cte_monthly_sales
)
SELECT
	brand_name,
    month,
    net_sales,
    previous_month_sales,
    FORMAT((net_sales - previous_month_sales)  / previous_month_sales,'P') AS percentage_change
FROM cte_previous_sales;

-- ============================================================
--  Question 8 — LEAD
--  a) For each customer, show order_id, order_date and the
--     order_date of their NEXT order as next_order_date.
--  b) Add a column days_to_next_order using DATEDIFF.
--     Orders with no next order should show NULL.
--  c) Repeat part (a) but use the third argument of LEAD to
--     replace NULL with '2099-12-31'.
-- ============================================================

-- Part a:
SELECT
	customer_id,
	order_id,
	order_date,
	LEAD(order_date,1) OVER(PARTITION BY customer_id ORDER BY order_date) AS next_order_date
FROM sales.orders;

-- Part b:
WITH cte_next_order AS
(
    SELECT
        customer_id,
        order_id,
        order_date,
        LEAD(order_date,1) OVER(PARTITION BY customer_id ORDER BY order_date) AS next_order_date
    FROM sales.orders
)

SELECT
    customer_id,
    order_id,
    order_date,
    next_order_date,
    DATEDIFF(DAY, order_date, next_order_date) AS days_to_next_order
FROM cte_next_order;

-- Part c:
SELECT
	customer_id,
	order_id,
	order_date,
	LEAD(order_date,1,'2099-12-31') OVER(PARTITION BY customer_id ORDER BY order_date) AS next_order_date
FROM sales.orders;

-- ============================================================
--  Question 9 — Running Total
--  a) Show each order's order_id, order_date and its total
--     order value, together with a running total of the order
--     value ordered by order_date, order_id.
--     Hint: SUM(...) OVER (ORDER BY order_date, order_id).
--  b) Restart the running total for every store_id
--     (PARTITION BY store_id).
-- ============================================================

-- Part a:
SELECT
    o.order_id,
    o.order_date,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_order_value,
    SUM(SUM(oi.quantity * oi.list_price * (1 - oi.discount))) OVER(ORDER BY o.order_date, o.order_id) AS running_total
FROM sales.orders o
INNER JOIN sales.order_items oi
    ON o.order_id = oi.order_id
GROUP BY o.order_id, o.order_date;

-- Part b:
SELECT
    o.store_id,
    o.order_id,
    o.order_date,
    SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_order_value,
    SUM(SUM(oi.quantity * oi.list_price * (1 - oi.discount))) OVER(PARTITION BY o.store_id ORDER BY o.order_date, o.order_id) AS running_total
FROM sales.orders o
INNER JOIN sales.order_items oi
ON o.order_id = oi.order_id
GROUP BY o.store_id, o.order_id, o.order_date;


-- ============================================================
--  Question 10 — Challenge
--  Build a report for the year 2017 with one row per month:
--    month, total_sales, previous_month_sales,
--    sales_change (in %), and sales_rank
--    (rank of the month by total_sales, highest first).
--  Use a CTE for the monthly .totals and combine LAG with
--  RANK in the final SELECT
-- ============================================================

-- Write your query below:
with cte_monthly_sales AS
(
    SELECT
        MONTH(order_date) AS month,
        SUM(quantity * list_price * (1 - discount)) AS total_sales
    FROM sales.orders o
    JOIN sales.order_items oi
    ON o.order_id = oi.order_id
    WHERE YEAR(order_date) = 2017
    GROUP BY MONTH(order_date)
),

cte_previous_sales AS
(
    SELECT
        month,
        total_sales,
        LAG(total_sales) OVER(ORDER BY month) AS previous_month_sales
    FROM cte_monthly_sales
)

SELECT
    month,
    total_sales,
    previous_month_sales,
    FORMAT((total_sales - previous_month_sales) / previous_month_sales, 'P') AS sales_change,
    RANK() OVER(ORDER BY total_sales DESC) AS sales_rank
FROM cte_previous_sales
ORDER BY month;







