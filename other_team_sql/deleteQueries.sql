USE bakery;

---------------------------------------------------------
-- DELETE – remove attendance records older than one year
---------------------------------------------------------
SET SQL_SAFE_UPDATES = 1; # check what will be deleted

SELECT attendance_id, work_date
FROM Attendance
WHERE YEAR(work_date) = 2024;

SET SQL_SAFE_UPDATES = 0; # delete

DELETE FROM Attendance
WHERE YEAR(work_date) = 2024;



---------------------------------------------------------
-- DELETE – remove leave requests rejected more than a year ago
---------------------------------------------------------
SET SQL_SAFE_UPDATES = 1; # check what will be deleted

SELECT *
FROM Leaves
WHERE status = 'Rejected'
  AND end_date < DATE_SUB(CURDATE(), INTERVAL 1 YEAR);

SET SQL_SAFE_UPDATES = 0;# delete

DELETE FROM Leaves
WHERE status   = 'Rejected'
  AND end_date < DATE_SUB(CURDATE(), INTERVAL 1 YEAR);




---------------------------------------------------------
-- DELETE – remove salaries of employees marked as "Fired"
---------------------------------------------------------
SELECT * # check what will be deleted
FROM Salaries
WHERE employee_id IN (
    SELECT employee_id
    FROM Employees
    WHERE status = 'Fired'
);

DELETE FROM Salaries # delete
WHERE employee_id IN (
    SELECT employee_id
    FROM Employees
    WHERE status = 'Fired'
);