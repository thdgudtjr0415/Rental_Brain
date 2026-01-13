/* ==========================================================
   id_sequence 자동 재계산 (현재 더미데이터 기준) - 안전 버전
   - 도메인-연도-시퀀스 형식인 코드만 반영
   - TRUNCATE 후 전체 재적재
========================================================== */

TRUNCATE TABLE id_sequence;

INSERT INTO id_sequence (domain, year, last_number)
SELECT domain, yr, MAX(seq) AS last_number
FROM (
    -- CUSTOMER
    SELECT 'CUS' AS domain,
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(customer_code,'-',2),'-',-1) AS UNSIGNED) AS yr,
           CAST(SUBSTRING_INDEX(customer_code,'-',-1) AS UNSIGNED) AS seq
    FROM customer
    WHERE customer_code REGEXP '^CUS-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- EMPLOYEE
    SELECT 'EMP',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(employee_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(employee_code,'-',-1) AS UNSIGNED)
    FROM employee
    WHERE employee_code REGEXP '^EMP-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- ITEM
    SELECT 'ITE',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(item_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(item_code,'-',-1) AS UNSIGNED)
    FROM item
    WHERE item_code REGEXP '^ITE-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- SURVEY
    SELECT 'SUR',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(survey_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(survey_code,'-',-1) AS UNSIGNED)
    FROM survey
    WHERE survey_code REGEXP '^SUR-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- COUPON
    SELECT 'COU',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(coupon_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(coupon_code,'-',-1) AS UNSIGNED)
    FROM coupon
    WHERE coupon_code REGEXP '^COU-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- PROMOTION
    SELECT 'PRO',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(promotion_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(promotion_code,'-',-1) AS UNSIGNED)
    FROM promotion
    WHERE promotion_code REGEXP '^PRO-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- CONTRACT
    SELECT 'CON',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(contract_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(contract_code,'-',-1) AS UNSIGNED)
    FROM contract
    WHERE contract_code REGEXP '^CON-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- QUOTE
    SELECT 'QUO',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(quote_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(quote_code,'-',-1) AS UNSIGNED)
    FROM quote
    WHERE quote_code REGEXP '^QUO-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- FEEDBACK
    SELECT 'FDB',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(feedback_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(feedback_code,'-',-1) AS UNSIGNED)
    FROM feedback
    WHERE feedback_code REGEXP '^FDB-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- CUSTOMER_SUPPORT
    SELECT 'CSU',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(customer_support_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(customer_support_code,'-',-1) AS UNSIGNED)
    FROM customer_support
    WHERE customer_support_code REGEXP '^CSU-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- AFTER_SERVICE
    SELECT 'AFT',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(after_service_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(after_service_code,'-',-1) AS UNSIGNED)
    FROM after_service
    WHERE after_service_code REGEXP '^AFT-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- PAY_OVERDUE
    SELECT 'POD',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(pay_overdue_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(pay_overdue_code,'-',-1) AS UNSIGNED)
    FROM pay_overdue
    WHERE pay_overdue_code REGEXP '^POD-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- ITEM_OVERDUE
    SELECT 'IOD',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(item_overdue_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(item_overdue_code,'-',-1) AS UNSIGNED)
    FROM item_overdue
    WHERE item_overdue_code REGEXP '^IOD-[0-9]{4}-[0-9]+$'

    UNION ALL
    -- APPROVAL
    SELECT 'APP',
           CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(approval_code,'-',2),'-',-1) AS UNSIGNED),
           CAST(SUBSTRING_INDEX(approval_code,'-',-1) AS UNSIGNED)
    FROM approval
    WHERE approval_code REGEXP '^APP-[0-9]{4}-[0-9]+$'
) x
GROUP BY domain, yr;

COMMIT;

-- 1. 고객 코드(CUS) 시퀀스 맞추기
INSERT INTO id_sequence (domain, year, last_number)
SELECT 'CUS', 2025, IFNULL(MAX(CAST(SUBSTRING_INDEX(customer_code, '-', -1) AS UNSIGNED)), 0)
FROM customer
WHERE customer_code LIKE 'CUS-2025-%'
ON DUPLICATE KEY UPDATE last_number = VALUES(last_number);

-- 2. AS 코드(AFT) 시퀀스 맞추기
INSERT INTO id_sequence (domain, year, last_number)
SELECT 'AFT', 2025, IFNULL(MAX(CAST(SUBSTRING_INDEX(after_service_code, '-', -1) AS UNSIGNED)), 0)
FROM after_service
WHERE after_service_code LIKE 'AFT-2025-%'
ON DUPLICATE KEY UPDATE last_number = VALUES(last_number);

-- 3. 문의 코드(CSU) 시퀀스 맞추기
INSERT INTO id_sequence (domain, year, last_number)
SELECT 'CSU', 2025, IFNULL(MAX(CAST(SUBSTRING_INDEX(customer_support_code, '-', -1) AS UNSIGNED)), 0)
FROM customer_support
WHERE customer_support_code LIKE 'CSU-2025-%'
ON DUPLICATE KEY UPDATE last_number = VALUES(last_number);

-- 4. 피드백 코드(FDB) 시퀀스 맞추기
INSERT INTO id_sequence (domain, year, last_number)
SELECT 'FDB', 2025, IFNULL(MAX(CAST(SUBSTRING_INDEX(feedback_code, '-', -1) AS UNSIGNED)), 0)
FROM feedback
WHERE feedback_code LIKE 'FDB-2025-%'
ON DUPLICATE KEY UPDATE last_number = VALUES(last_number);

-- 5. 계약코드(CON) 시퀀스 맞추기
INSERT INTO id_sequence (domain, year, last_number)
SELECT 'CON', 2025, IFNULL(MAX(CAST(SUBSTRING_INDEX(contract_code, '-', -1) AS UNSIGNED)), 0)
FROM contract
WHERE contract_code LIKE 'CON-2025-%'
ON DUPLICATE KEY UPDATE last_number = VALUES(last_number);

-- 6. 결재코드(APP) 시퀀스 맞추기
INSERT INTO id_sequence (domain, year, last_number)
SELECT 'APP', 2025, IFNULL(MAX(CAST(SUBSTRING_INDEX(approval_code, '-', -1) AS UNSIGNED)), 0)
FROM approval
WHERE approval_code LIKE 'APP-2025-%'
ON DUPLICATE KEY UPDATE last_number = VALUES(last_number);

COMMIT;
