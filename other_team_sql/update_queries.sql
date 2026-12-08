USE bakery;

/* =====================================================
   UPDATE – 3 update queries
   ===================================================== */

---------------------------------------------------------
-- If a leave is approved and today is within its range, mark it as an active leave 
---------------------------------------------------------
SET SQL_SAFE_UPDATES = 0; # required for the query to run


UPDATE Leaves
SET status = 'Ongoing'
WHERE status = 'Approved'
  AND CURDATE() BETWEEN start_date AND end_date;

SET SQL_SAFE_UPDATES = 1; # restore safe mode at the end


---------------------------------------------------------
-- Set each department's manager to its most senior active employee.
---------------------------------------------------------
SET SQL_SAFE_UPDATES = 0; # required for the query to run

UPDATE Departments d
JOIN (
    SELECT 
        department_id,
        MIN(hire_date) AS first_hire
        # find the earliest hire date (most senior)
    FROM Employees
    WHERE department_id IS NOT NULL
      AND status = 'Active'   # only active employees are manager candidates
    GROUP BY department_id    # first hire date per department
) AS x                            
    ON d.department_id = x.department_id    # join departments to their first hire date
JOIN Employees e 
    ON e.department_id = d.department_id   # join employees again to find that employee
   AND e.hire_date = x.first_hire  # the employee hired on the earliest date
   AND e.status = 'Active'   # make sure the employee is active (not Inactive)
SET d.manager_id = e.employee_id; # set the most senior active employee as manager


SET SQL_SAFE_UPDATES = 1; # restore safe mode at the end

---------------------------------------------------------
-- Add 250 NIS to the total salary of every female employee
---------------------------------------------------------
SET SQL_SAFE_UPDATES = 0; # required for the query to run

UPDATE Salaries s
JOIN Employees e ON s.employee_id = e.employee_id
SET 
    s.total_salary = s.total_salary + 250
WHERE e.gender = 'Female';

SET SQL_SAFE_UPDATES = 1; # restore safe mode at the end

# helper to compare before/after and see the update
SELECT 
    s.employee_id,
    e.first_name,
    e.last_name,
    e.gender,
    s.bonus,
    s.total_salary
FROM Salaries s
JOIN Employees e ON s.employee_id = e.employee_id
WHERE e.gender = 'Female';
