-- ============================================================================
-- UrbanCart India: Profit Margin Leakage Analysis (SQL Portfolio Queries)
-- Techniques: CTEs, Window Functions (LAG, DENSE_RANK), CASE, Multi-Table Joins
-- ============================================================================

-- Q1: Year-over-Year Financial Performance (Revenue Growth vs. Margin Drop)
WITH order_financials AS (
	SELECT
		o.order_id,
		strftime('%Y', o.order_date) AS order_year,
		o.order_status,
		o.quantity * o.unit_price AS gross_revenue,
		(o.quantity * o.unit_price * (1 - o.discount_pct)) - COALESCE(r.refund_amount, 0) AS net_revenue,
		CASE WHEN o.order_status = 'Delivered' THEN o.quantity * p.unit_cost ELSE 0 END AS cogs,
		o.shipping_cost + COALESCE(r.return_shipping_cost, 0) AS total_logistics_cost,
		o.discount_pct
	FROM orders o
	JOIN products p ON o.product_id = p.product_id
	LEFT JOIN returns r ON o.order_id = r.order_id
	WHERE o.order_status != 'Cancelled'
)
SELECT
	order_year,
	COUNT(order_id) AS total_orders,
	ROUND(SUM(gross_revenue), 2) AS gross_revenue,
	ROUND(SUM(net_revenue), 2) AS net_revenue,
	ROUND(AVG(discount_pct) * 100, 2) AS avg_discount_pct,
	ROUND(SUM(net_revenue - cogs - total_logistics_cost), 2) AS net_profit,
	ROUND(SUM(net_revenue - cogs - total_logistics_cost) * 100.0 / SUM(net_revenue), 2) AS profit_margin_pct
FROM order_financials
GROUP BY order_year
ORDER BY order_year;


-- Q2: Half-Yearly Margin Erosion Trend (Using LAG Window Function)
WITH half_year_base AS (
	SELECT
		strftime('%Y', o.order_date) || '-' ||
			CASE WHEN CAST(strftime('%m', o.order_date) AS INTEGER) <= 6 THEN 'H1' ELSE 'H2' END AS period,
		o.order_id,
		o.discount_pct,
		(o.quantity * o.unit_price * (1 - o.discount_pct)) - COALESCE(r.refund_amount, 0) AS net_revenue,
		CASE WHEN o.order_status = 'Delivered' THEN o.quantity * p.unit_cost ELSE 0 END AS cogs,
		o.shipping_cost + COALESCE(r.return_shipping_cost, 0) AS logistics_cost
	FROM orders o
	JOIN products p ON o.product_id = p.product_id
	LEFT JOIN returns r ON o.order_id = r.order_id
	WHERE o.order_status != 'Cancelled'
),
period_summary AS (
	SELECT
		period,
		COUNT(order_id) AS orders,
		ROUND(SUM(net_revenue), 2) AS net_revenue,
		ROUND(AVG(discount_pct) * 100, 2) AS avg_discount_pct,
		ROUND(SUM(net_revenue - cogs - logistics_cost), 2) AS net_profit,
		ROUND(SUM(net_revenue - cogs - logistics_cost) * 100.0 / SUM(net_revenue), 2) AS margin_pct
	FROM half_year_base
	GROUP BY period
)
SELECT
	period,
	orders,
	net_revenue,
	avg_discount_pct,
	net_profit,
	margin_pct,
	ROUND(margin_pct - LAG(margin_pct) OVER (ORDER BY period), 2) AS margin_change_pts
FROM period_summary
ORDER BY period;


-- Q3: Discount Tier Impact on Profit Margin (CASE Bucketing)
WITH order_calc AS (
	SELECT
		CASE
			WHEN o.discount_pct = 0 THEN '1. No Discount (0%)'
			WHEN o.discount_pct <= 0.15 THEN '2. Low (1%-15%)'
			WHEN o.discount_pct <= 0.30 THEN '3. Medium (16%-30%)'
			ELSE '4. Heavy (>30%)'
		END AS discount_tier,
		o.order_id,
		(o.quantity * o.unit_price * (1 - o.discount_pct)) - COALESCE(r.refund_amount, 0) AS net_revenue,
		CASE WHEN o.order_status = 'Delivered' THEN o.quantity * p.unit_cost ELSE 0 END AS cogs,
		o.shipping_cost + COALESCE(r.return_shipping_cost, 0) AS logistics_cost
	FROM orders o
	JOIN products p ON o.product_id = p.product_id
	LEFT JOIN returns r ON o.order_id = r.order_id
	WHERE o.order_status != 'Cancelled'
)
SELECT
	discount_tier,
	COUNT(order_id) AS total_orders,
	ROUND(SUM(net_revenue), 2) AS net_revenue,
	ROUND(SUM(net_revenue - cogs - logistics_cost), 2) AS net_profit,
	ROUND(SUM(net_revenue - cogs - logistics_cost) * 100.0 / SUM(net_revenue), 2) AS profit_margin_pct
FROM order_calc
GROUP BY discount_tier
ORDER BY discount_tier;


-- Q4: Payment Method & COD Return Leakage
SELECT
	o.payment_method,
	COUNT(o.order_id) AS total_orders,
	SUM(CASE WHEN o.order_status = 'Returned' THEN 1 ELSE 0 END) AS returned_orders,
	ROUND(SUM(CASE WHEN o.order_status = 'Returned' THEN 1 ELSE 0 END) * 100.0 / COUNT(o.order_id), 2) AS return_rate_pct,
	ROUND(SUM(COALESCE(r.refund_amount, 0)), 2) AS total_refunds,
	ROUND(SUM(CASE WHEN o.order_status = 'Returned' THEN o.shipping_cost + COALESCE(r.return_shipping_cost, 0) ELSE 0 END), 2) AS wasted_shipping_cost
FROM orders o
LEFT JOIN returns r ON o.order_id = r.order_id
WHERE o.order_status != 'Cancelled'
GROUP BY o.payment_method
ORDER BY return_rate_pct DESC;


-- Q5: Top Toxic SKUs by Return Rate (Using DENSE_RANK Window Function)
WITH sku_stats AS (
	SELECT
		p.product_id,
		p.product_name,
		p.category,
		COUNT(o.order_id) AS total_orders,
		SUM(CASE WHEN o.order_status = 'Returned' THEN 1 ELSE 0 END) AS returned_orders,
		ROUND(SUM(CASE WHEN o.order_status = 'Returned' THEN 1 ELSE 0 END) * 100.0 / COUNT(o.order_id), 2) AS return_rate_pct,
		ROUND(SUM(CASE WHEN o.order_status = 'Returned' THEN o.shipping_cost + COALESCE(r.return_shipping_cost, 0) ELSE 0 END), 2) AS reverse_logistics_loss
	FROM orders o
	JOIN products p ON o.product_id = p.product_id
	LEFT JOIN returns r ON o.order_id = r.order_id
	WHERE o.order_status != 'Cancelled'
	GROUP BY p.product_id, p.product_name, p.category
),
ranked_skus AS (
	SELECT
		*,
		DENSE_RANK() OVER (ORDER BY return_rate_pct DESC) AS risk_rank
	FROM sku_stats
)
SELECT
	risk_rank,
	product_id,
	product_name,
	category,
	total_orders,
	returned_orders,
	return_rate_pct,
	reverse_logistics_loss
FROM ranked_skus
WHERE risk_rank <= 8
ORDER BY risk_rank;


-- Q6: Acquisition Channel Profitability
WITH channel_perf AS (
	SELECT
		c.acquisition_channel,
		COUNT(o.order_id) AS total_orders,
		ROUND(AVG(o.discount_pct) * 100, 2) AS avg_discount_pct,
		ROUND(SUM((o.quantity * o.unit_price * (1 - o.discount_pct)) - COALESCE(r.refund_amount, 0)), 2) AS net_revenue,
		ROUND(SUM(
			((o.quantity * o.unit_price * (1 - o.discount_pct)) - COALESCE(r.refund_amount, 0))
			- (CASE WHEN o.order_status = 'Delivered' THEN o.quantity * p.unit_cost ELSE 0 END)
			- (o.shipping_cost + COALESCE(r.return_shipping_cost, 0))
		), 2) AS net_profit
	FROM orders o
	JOIN customers c ON o.customer_id = c.customer_id
	JOIN products p ON o.product_id = p.product_id
	LEFT JOIN returns r ON o.order_id = r.order_id
	WHERE o.order_status != 'Cancelled'
	GROUP BY c.acquisition_channel
)
SELECT
	acquisition_channel,
	total_orders,
	avg_discount_pct,
	net_revenue,
	net_profit,
	ROUND(net_profit * 100.0 / net_revenue, 2) AS profit_margin_pct
FROM channel_perf
ORDER BY profit_margin_pct ASC;
