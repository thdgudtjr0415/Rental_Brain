DROP VIEW IF EXISTS stocked_item;
-- view에서는 id에 auto_increment를 적용하는 것이 불가능, 피그마에서의 자산ID는 넣을거라면 프론트에서 처리해야 할 듯
CREATE VIEW stocked_item AS
    SELECT
           A.name AS ITEM_NAME,
           B.name AS CATEGORY_NAME,
           A.monthly_price,
           count(*) AS ITEM_COUNT,
           A.status,
           SUM(A.sales) AS WHOLE_SALES,
           SUM(A.repair_cost) AS WHOLE_REPAIR_COST
      FROM item A
      LEFT JOIN item_category B ON A.category_id = B.id
     GROUP BY A.name, A.status;

DROP VIEW IF EXISTS v_approval_payment_manage;

CREATE OR REPLACE VIEW v_approval_payment_manage AS
SELECT
    am.id                 AS approval_mapping_id,
    am.emp_id             AS approver_emp_id,
    am.step               AS approval_step,
    am.is_approved        AS is_approved,
    am.reject_reason      AS reject_reason,

    a.id                  AS approval_id,
    a.approval_code       AS approval_code,
    a.title               AS approval_title,
    a.request_date        AS request_date,
    a.approval_date       AS approval_date,
    a.status              AS approval_status,
    a.emp_id              AS request_emp_id,
    a.contract_id         AS contract_id,

    c.name                AS contract_name,
    c.status              AS contract_status,
    c.total_amount        AS total_amount,

    e.employee_code       AS employee_code,
    e.name                AS employee_name,
    p.position_name       AS position_name,

    ae.name               AS approver_name,
    ap.position_name      AS approver_position_name

FROM approval_mapping am
JOIN approval a
  ON am.approval_id = a.id

LEFT JOIN contract c
  ON a.contract_id = c.id

-- 요청자
LEFT JOIN employee e
  ON a.emp_id = e.id
LEFT JOIN emp_position p
  ON e.position_id = p.id

-- 승인자
LEFT JOIN employee ae
  ON am.emp_id = ae.id
LEFT JOIN emp_position ap
  ON ae.position_id = ap.id;
