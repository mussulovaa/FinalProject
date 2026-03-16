#1. Клиенты с непрерывной историей (каждый месяц есть операции)
WITH monthly_activity AS (
    SELECT
        id_client,
        DATE_FORMAT(date_new,'%Y-%m') AS month
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY id_client, DATE_FORMAT(date_new,'%Y-%m')
)

SELECT id_client
FROM monthly_activity
GROUP BY id_client
HAVING COUNT(DISTINCT month) = 12;

#2. Метрики по этим клиентам
WITH monthly AS (
    SELECT
        id_client,
        DATE_FORMAT(date_new,'%Y-%m') month,
        SUM(sum_payment) monthly_sum
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY id_client, month
)

SELECT
    t.id_client,
    AVG(sum_payment) avg_check,
    AVG(monthly_sum) avg_month_sum,
    COUNT(id_check) total_operations
FROM transactions t
JOIN monthly m
ON t.id_client = m.id_client
GROUP BY t.id_client;

#3. Показатели по месяцам
SELECT
    DATE_FORMAT(date_new,'%Y-%m') month,
    AVG(sum_payment) avg_check,
    COUNT(id_check) / COUNT(DISTINCT id_client) avg_operations,
    COUNT(DISTINCT id_client) active_clients
FROM transactions
GROUP BY month
ORDER BY month;

#4. Доля операций и доля суммы по месяцам
WITH monthly_stats AS (
    SELECT
        DATE_FORMAT(date_new,'%Y-%m') month,
        COUNT(*) operations,
        SUM(sum_payment) amount
    FROM transactions
    GROUP BY month
),
year_total AS (
    SELECT
        COUNT(*) total_operations,
        SUM(sum_payment) total_amount
    FROM transactions
)

SELECT
    m.month,
    m.operations,
    m.amount,
    m.operations / y.total_operations operation_share,
    m.amount / y.total_amount amount_share
FROM monthly_stats m
CROSS JOIN year_total y
ORDER BY m.month;

#5. % M / F / NA по месяцам + доля затрат
SELECT
    DATE_FORMAT(t.date_new,'%Y-%m') month,
    COALESCE(c.gender,'NA') gender,
    COUNT(*) operations,
    SUM(t.sum_payment) spend,
    COUNT(*) *100 /
        SUM(COUNT(*)) OVER(PARTITION BY DATE_FORMAT(t.date_new,'%Y-%m')) gender_percent,
    SUM(t.sum_payment)*100 /
        SUM(SUM(t.sum_payment)) OVER(PARTITION BY DATE_FORMAT(t.date_new,'%Y-%m')) spend_percent
FROM transactions t
JOIN customers c
ON t.id_client=c.id_client
GROUP BY month, gender
ORDER BY month;

#6. Возрастные группы (шаг 10 лет)
SELECT
    CASE
        WHEN age IS NULL THEN 'NA'
        ELSE CONCAT(FLOOR(age/10)*10,'-',FLOOR(age/10)*10+9)
    END age_group,
    COUNT(*) operations,
    SUM(t.sum_payment) amount
FROM transactions t
JOIN customers c
ON t.id_client=c.id_client
GROUP BY age_group
ORDER BY age_group;

#7. Поквартальная статистика возрастных групп
SELECT
    CONCAT(YEAR(date_new),' Q',QUARTER(date_new)) quarter,
    CASE
        WHEN age IS NULL THEN 'NA'
        ELSE CONCAT(FLOOR(age/10)*10,'-',FLOOR(age/10)*10+9)
    END age_group,
    COUNT(*) operations,
    SUM(sum_payment) amount,
    AVG(sum_payment) avg_check
FROM transactions t
JOIN customers c
ON t.id_client=c.id_client
GROUP BY quarter, age_group
ORDER BY quarter, age_group;