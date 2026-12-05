/* Project: "Secrets of Darkwood"
 * Project Objective: Study the impact of player characteristics and their game characters 
 * on purchasing the in-game currency "heavenly petals", as well as evaluate 
 * player activity when making in-game purchases.
 * 
 * Date: 27.09.2026
 */

-- Part 1. Exploratory Data Analysis
-- Task 1. Investigating the share of paying players

-- 1.1. Share of paying users across all data:
SELECT 
    COUNT(id) AS total_users,
    SUM(payer) AS total_paying_users,
    ROUND(AVG(payer)::NUMERIC * 100.0, 2) AS payer_users_share_pct
FROM fantasy.users;

-- 1.2. Share of paying users by character race
SELECT
    r.race AS "Character Race",
    COUNT(u.id) AS total_users_in_race,
    SUM(u.payer) AS paying_users_in_race,
    ROUND(AVG(u.payer)::NUMERIC * 100.0, 2) AS paying_users_share_pct
FROM fantasy.users u
JOIN fantasy.race r ON r.race_id = u.race_id
GROUP BY r.race_id, r.race
ORDER BY total_users_in_race DESC;


-- 2.1. Statistical indicators for the amount field
SELECT
    COUNT(amount) AS total_transactions,
    SUM(amount) AS total_amount_sum,
    MIN(amount) FILTER (WHERE amount > 0) AS min_amount_clean,
    MAX(amount) AS max_amount,
    AVG(amount) FILTER (WHERE amount > 0)::NUMERIC(10, 2) AS avg_amount_clean,
    PERCENTILE_CONT(0.5) WITHIN GROUP(ORDER BY amount)::NUMERIC(10, 2) AS median_amount,
    STDDEV(amount)::NUMERIC(10, 2) AS stand_dev_amount
FROM fantasy.events;


-- 2.2. Anomalous zero purchases
SELECT
    COUNT(transaction_id) FILTER (WHERE amount = 0) AS total_amount_zero,
    ROUND(COUNT(transaction_id) FILTER (WHERE amount = 0)::NUMERIC / COUNT(transaction_id)::NUMERIC * 100.0, 2) AS zero_from_total_amount
FROM fantasy.events;

-- 2.3. Popular epic items
SELECT
    i.game_items AS "Item Name",
    COUNT(e.transaction_id) AS total_items_sold,
    ROUND(COUNT(e.transaction_id)::NUMERIC / (SELECT COUNT(*) FROM fantasy.events WHERE amount > 0)::NUMERIC * 100.0, 2) AS popular_items_pct,
    ROUND(
        COUNT(DISTINCT e.id)::NUMERIC / 
        (SELECT COUNT(DISTINCT id) FROM fantasy.events WHERE amount > 0)::NUMERIC * 100.0, 2
    ) AS buyers_share_pct
FROM fantasy.events e
JOIN fantasy.items i ON i.item_code = e.item_code
WHERE e.amount > 0 OR e.amount IS NULL
GROUP BY i.game_items 
ORDER BY total_items_sold DESC;

-- Part 2. Solving Ad-hoc Tasks
-- Task 2. Dependence of player activity on character race
WITH info_users_race AS (
	SELECT
		u.race_id,
		COUNT(DISTINCT u.id) AS total_registration 
	FROM fantasy.users u 
	GROUP BY u.race_id 
),
info_users_race_transaction AS (
	SELECT 
		u.race_id,
		r.race,
		COUNT(DISTINCT e.id) AS unique_users,
		COUNT(e.transaction_id) AS total_transaction,
		SUM(e.amount) AS total_amount,
		COUNT(DISTINCT u.id) FILTER(WHERE u.payer = 1) AS users_payer
	FROM fantasy.events e
	JOIN fantasy.users u ON e.id = u.id 
	JOIN fantasy.race r ON r.race_id = u.race_id 
	WHERE e.amount > 0
	GROUP BY u.race_id, r.race 
)
SELECT
	r.race AS "Race Name",
	iur.total_registration AS "1. Registered Players",
	iusrt.unique_users AS "2. Number of Buyers",
	ROUND(iusrt.unique_users / iur.total_registration::NUMERIC * 100.0, 2) AS "3. Share of Buyers",
	ROUND(iusrt.users_payer / iusrt.unique_users::NUMERIC * 100.0, 2) AS "4. Share of Paying Users",
	ROUND(iusrt.total_transaction / iusrt.unique_users::NUMERIC, 2) AS "5. Avg Number of Purchases",
	ROUND(iusrt.total_amount::numeric / iusrt.total_transaction::NUMERIC, 2) AS "6. Avg Purchase Cost",
	ROUND(iusrt.total_amount::numeric / iusrt.unique_users::NUMERIC, 2) AS "7. Avg Total Spending"
FROM fantasy.race r
LEFT JOIN info_users_race_transaction iusrt ON iusrt.race_id = r.race_id 
LEFT JOIN info_users_race iur ON iur.race_id = r.race_id 
ORDER BY "7. Avg Total Spending" DESC;
