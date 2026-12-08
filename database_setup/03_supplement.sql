-- =====================================================================
-- Supplementary sample data for the local database.
-- The original data files do not cover columns/tables that the WPF app
-- uses (prices, costs, recipe yields, recipe items, HR tables), so they
-- are generated here. Values are reproducible (fixed random seed).
-- =====================================================================
SET client_encoding = 'UTF8';
SELECT setseed(0.42);

-- ---------- shift types ----------
UPDATE shift SET shift_type = CASE start_hour
    WHEN 7 THEN 'Morning' WHEN 15 THEN 'Evening' ELSE 'Night' END;

-- ---------- product prices (by category) ----------
UPDATE product SET price = ROUND((CASE category
    WHEN 'Breads' THEN 12 + random() * 18
    WHEN 'Cakes'  THEN 25 + random() * 60
    ELSE               10 + random() * 20 END)::numeric, 2);

-- ---------- ingredient cost per unit ----------
UPDATE ingredient SET cost_per_unit = ROUND((CASE unit
    WHEN 'kg'  THEN 4 + random() * 46
    WHEN 'L'   THEN 3 + random() * 27
    WHEN 'g'   THEN 0.05 + random() * 0.5
    WHEN 'mL'  THEN 0.02 + random() * 0.2
    ELSE            0.5 + random() * 2 END)::numeric, 2);

-- ---------- recipe yields ----------
UPDATE recipe SET yield_units = 10 + (recipe_id * 7) % 31;

-- ---------- recipe items: 4-6 ingredients per recipe ----------
INSERT INTO recipeitem (recipe_id, ingredient_id, quantity, unit)
SELECT r.recipe_id, i.ingredient_id,
       ROUND((CASE i.unit
           WHEN 'kg' THEN 0.05 + random() * 0.55
           WHEN 'L'  THEN 0.05 + random() * 0.35
           WHEN 'g'  THEN 2 + random() * 38
           WHEN 'mL' THEN 5 + random() * 75
           ELSE           1 + floor(random() * 3) END)::numeric, 3),
       i.unit
FROM recipe r
CROSS JOIN LATERAL (
    SELECT ing.ingredient_id, ing.unit
    FROM ingredient ing
    ORDER BY md5(r.recipe_id::text || '-' || ing.ingredient_id::text)
    LIMIT 4 + r.recipe_id % 3
) i;

-- ---------- HR: jobs and departments ----------
INSERT INTO jobs (job_title, base_salary, description) VALUES
    ('Baker',     58.00, 'Hourly rate - baking'),
    ('Prep',      45.00, 'Hourly rate - preparation'),
    ('Manager',   85.00, 'Hourly rate - shift management'),
    ('Packaging', 40.00, 'Hourly rate - packaging');

INSERT INTO departments (department_name) VALUES
    ('Production'), ('Preparation'), ('Management'), ('Logistics');

UPDATE employees e SET
    job_id = j.job_id,
    department_id = d.department_id,
    status = 'Active',
    hire_date = DATE '2022-01-01' + (e.employee_id * 23) % 700
FROM jobs j, departments d
WHERE j.job_title = e.role
  AND d.department_name = CASE e.role
        WHEN 'Baker' THEN 'Production' WHEN 'Prep' THEN 'Preparation'
        WHEN 'Manager' THEN 'Management' ELSE 'Logistics' END;

UPDATE departments d SET manager_id = (
    SELECT min(employee_id) FROM employees WHERE role = 'Manager')
WHERE d.department_name = 'Management';

-- ---------- attendance: one record per assignment ----------
INSERT INTO attendance (employee_id, shift_id, work_date, check_in, check_out, hours_worked)
SELECT a.employee_id, a.shift_id, s.shift_date,
       make_time(s.start_hour::int, 0, 0),
       make_time(s.end_hour::int, 0, 0),
       8.00
FROM assignment a
JOIN shift s ON s.shift_id = a.shift_id;

-- ---------- salaries: monthly, for the latest year that has production data ----------
-- (the "top employees" report compares bonuses with production output of that year)
INSERT INTO salaries (employee_id, pay_date, base_salary, bonus, total_salary)
SELECT employee_id, pay_date, base, bonus, base + bonus
FROM (
    SELECT e.employee_id,
           (make_date((SELECT EXTRACT(YEAR FROM MAX(bake_date))::int FROM production), 1, 10)
               + (n || ' month')::interval)::date AS pay_date,
           j.base_salary * 160 AS base,
           ROUND((random() * 1500)::numeric, 2) AS bonus
    FROM employees e
    JOIN jobs j ON j.job_id = e.job_id
    CROSS JOIN generate_series(0, 11) n
) s
WHERE pay_date <= CURRENT_DATE;

-- ---------- a few batches close to expiry (for the "expiring soon" report) ----------
INSERT INTO batch (ingredient_id, received_date, expiry_date, quantity_current, location)
SELECT ri.ingredient_id,
       CURRENT_DATE - 20,
       CURRENT_DATE + (3 + (ri.ingredient_id * 5) % 25),
       ROUND((5 + random() * 40)::numeric, 1),
       'Fridge'
FROM (SELECT DISTINCT ingredient_id FROM recipeitem ORDER BY ingredient_id LIMIT 12) ri;
