USE bakery;

---------------------------------------------------------
-- 1) Full employee list with employee details, department name and job title.
---------------------------------------------------------
SELECT 
    e.employee_id,
    e.first_name,
    e.last_name,
    d.department_name,
    j.job_title,
    e.hire_date
FROM Employees e
JOIN Departments d ON e.department_id = d.department_id
JOIN Jobs j        ON e.job_id = j.job_id
ORDER BY d.department_name, e.last_name, e.first_name;


---------------------------------------------------------
-- 2) Monthly payroll report for each department.
---------------------------------------------------------
SELECT 
    d.department_name,
    YEAR(s.pay_date)  AS pay_year, # year of the pay date
    MONTH(s.pay_date) AS pay_month, # month of the pay date
    COUNT(DISTINCT e.employee_id) AS num_employees_paid, # distinct employees paid in that department and month
    SUM(s.total_salary)          AS total_payroll, # total payroll for that department and month
    AVG(s.total_salary)          AS avg_salary # average salary for that department and month
FROM Salaries s
JOIN Employees e ON s.employee_id = e.employee_id # join of 3 tables
JOIN Departments d ON e.department_id = d.department_id
GROUP BY d.department_name, pay_year, pay_month # group by department, year and month
ORDER BY pay_year DESC, pay_month DESC, total_payroll DESC; # sort in the listed order


--Post-integration optimized query 
--2)
SELECT 
    d.department_name,
    EXTRACT(YEAR  FROM s.pay_date)  AS pay_year,
    EXTRACT(MONTH FROM s.pay_date)  AS pay_month,
    COUNT(DISTINCT e.employee_id)   AS num_employees_paid, 
    SUM(s.total_salary)             AS total_payroll,
    AVG(s.total_salary)             AS avg_salary 
FROM salaries s
JOIN employees e   ON s.employee_id = e.employee_id
JOIN departments d ON e.department_id = d.department_id
GROUP BY 
    d.department_name,
    pay_year,
    pay_month
ORDER BY 
    pay_year DESC,
    pay_month DESC,
    total_payroll DESC;

---------------------------------------------------------
-- 3) Who works overtime? Daily hours per employee, more than 8 hours.

---------------------------------------------------------
SELECT 
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    YEAR(a.work_date)  AS work_year,
    MONTH(a.work_date) AS work_month,
    SUM(a.hours_worked) AS total_hours
FROM Employees e
JOIN Attendance a ON e.employee_id = a.employee_id
GROUP BY e.employee_id, full_name, work_year, work_month
HAVING total_hours > 8
ORDER BY total_hours DESC;

--Post-integration optimized query
--3)
SELECT 
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    EXTRACT(YEAR  FROM a.work_date)  AS work_year,
    EXTRACT(MONTH FROM a.work_date)  AS work_month,
    SUM(a.hours_worked)              AS total_hours
FROM employees e
JOIN attendance a 
    ON e.employee_id = a.employee_id
GROUP BY 
    e.employee_id,
    full_name,
    work_year,
    work_month
HAVING 
    SUM(a.hours_worked) > 8
ORDER BY 
    total_hours DESC;


---------------------------------------------------------
-- 4) SELECT – employees currently on approved leave
---------------------------------------------------------
SELECT 
    e.employee_id,
    e.first_name,
    e.last_name,
    l.leave_type,
    l.start_date,
    l.end_date,
    l.status
FROM Leaves l
JOIN Employees e ON l.employee_id = e.employee_id
WHERE l.status = 'Approved'
  AND CURDATE() BETWEEN l.start_date AND l.end_date; # who is on leave on this date


---Post-integration optimized query
--4)
'''
The query “Employees currently on approved leave” returned empty, since the data provided does not contain any approved leaves whose end date covers the current date in the system.
For demonstration purposes, an alternative query was performed based on the date ranges available in the data.
'''
WITH max_dates AS (
  SELECT MAX(end_date) AS max_end
  FROM public.leaves
  WHERE status = 'Approved'
)
SELECT 
    e.employee_id,
    e.first_name,
    e.last_name,
    l.leave_type,
    l.start_date,
    l.end_date,
    l.status
FROM public.leaves l
JOIN public.employees e
  ON l.employee_id = e.employee_id
CROSS JOIN max_dates
WHERE l.status = 'Approved'
  AND l.end_date >= max_dates.max_end - INTERVAL '30 days'
ORDER BY l.end_date DESC;






---------------------------------------------------------
-- 5) Employees who never received a bonus 
---------------------------------------------------------
SELECT 
    e.employee_id,
    e.first_name,
    e.last_name,
    e.status
FROM Employees e
WHERE NOT EXISTS ( # return those for whom the condition does not hold
    SELECT 1 # check whether any row exists
    FROM Salaries s
    WHERE s.employee_id = e.employee_id
      AND s.bonus > 0 # for each employee in salaries, check for a bonus > 0
);


---------------------------------------------------------
-- 6) Top three employees by total bonus this year
---------------------------------------------------------
SELECT 
    e.employee_id, # employee id
    CONCAT(e.first_name, ' ', e.last_name) AS full_name, # first + last name as a new column
    SUM(s.bonus) AS total_bonus # total bonuses per employee
FROM Employees e
JOIN Salaries s ON e.employee_id = s.employee_id # join salaries to employees
WHERE YEAR(s.pay_date) = YEAR(CURDATE()) # only payments made this year 
GROUP BY e.employee_id, full_name # group by id and full name
ORDER BY total_bonus DESC # sort by bonus, highest first
LIMIT 3; # take only the top 3

---Post-integration optimized query
--)
SELECT 
    e.employee_id,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    SUM(s.bonus) AS total_bonus
FROM employees e
JOIN salaries s 
    ON e.employee_id = s.employee_id
WHERE EXTRACT(YEAR FROM s.pay_date) = EXTRACT(YEAR FROM CURRENT_DATE)
GROUP BY e.employee_id, full_name
ORDER BY total_bonus DESC
LIMIT 3;

---------------------------------------------------------
-- 7) All departments with each department's manager name (joined from Employees) and its number of employees.

---------------------------------------------------------
SELECT 
    d.department_id,
    d.department_name,
    d.manager_id,
    CONCAT(m.first_name, ' ', m.last_name) AS manager_name,
    COUNT(e.employee_id) AS num_employees
FROM Departments d
LEFT JOIN Employees m ON d.manager_id = m.employee_id    -- the manager
LEFT JOIN Employees e ON d.department_id = e.department_id  -- the department's employees
GROUP BY d.department_id, d.department_name, d.manager_id, manager_name
ORDER BY d.department_name;
