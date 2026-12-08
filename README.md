# Boutique – Bakery Management System

A desktop management system for a bakery kitchen: inventory and raw materials, product catalog, recipe building and management reports.
Built as a database course project: a **PostgreSQL** database designed from scratch, **integrated with another team's HR database**, and a **C# / WPF** client on top of it.

> The user interface is in Hebrew (right-to-left). The code, SQL and documentation are in English.

![Main menu](docs/screenshots/02_main_menu.png)

## Features

| Area | What it does |
|---|---|
| **Login** | Employee login by employee ID, checked against the database |
| **Inventory** | Add / edit / delete raw materials (unit, cost per unit, allergen flag), live search |
| **Product catalog** | Manage products, categories and prices |
| **Recipe builder** | Pick a product, then add or remove ingredients and quantities in its latest recipe version |
| **Reports** | Shift profitability, top employees (bonuses vs. output), inventory status and alerts, products to make from ingredients that expire soon |

## Tech stack

- **Database:** PostgreSQL 17 – constraints, foreign keys, views, CTEs, window functions
- **Client:** C# 12, .NET 8, WPF (XAML)
- **Data access:** Npgsql with parameterized queries
- **Tooling:** pgAdmin, PowerShell setup script

## Screenshots

| Login | Inventory |
|---|---|
| ![Login](docs/screenshots/01_login.png) | ![Inventory](docs/screenshots/03_inventory.png) |
| **Product catalog** | **Recipe builder** |
| ![Products](docs/screenshots/04_products.png) | ![Recipes](docs/screenshots/05_recipes.png) |
| **Report – shift profitability** | **Report – inventory status** |
| ![Shift profitability](docs/screenshots/06_report_shift_profitability.png) | ![Inventory status](docs/screenshots/07_report_inventory_status.png) |
| **Report – top employees** | **Report – expiring soon** |
| ![Top employees](docs/screenshots/09_report_top_employees.png) | ![Expiring soon](docs/screenshots/08_report_expiring_soon.png) |

## Database design

The kitchen database (ingredients, batches, recipes, production, stations, shifts) was merged with another team's HR database (employees, jobs, departments, salaries, attendance, leaves). Both teams had an employee table, so they were unified into one `employees` table. A mapping table (`hr_employee_map`) moves every HR foreign key to the new IDs (see [sql/04_integration.sql](sql/04_integration.sql)).

```mermaid
erDiagram
    INGREDIENT ||--o{ BATCH : "stocked in"
    INGREDIENT ||--o{ RECIPEITEM : "used in"
    RECIPE ||--|{ RECIPEITEM : contains
    PRODUCT ||--o{ RECIPE : "has versions"
    PRODUCT ||--o{ PRODUCTION : "produced in"
    RECIPE ||--o{ PRODUCTION : "follows"
    STATION ||--o{ PRODUCTION : "made at"
    SHIFT ||--o{ PRODUCTION : "during"
    EMPLOYEES ||--o{ PRODUCTION : leads
    EMPLOYEES ||--o{ ASSIGNMENT : "assigned to"
    SHIFT ||--o{ ASSIGNMENT : ""
    STATION ||--o{ ASSIGNMENT : ""
    EMPLOYEES ||--o{ ATTENDANCE : records
    SHIFT ||--o{ ATTENDANCE : ""
    EMPLOYEES ||--o{ SALARIES : "paid"
    EMPLOYEES ||--o{ LEAVES : requests
    JOBS ||--o{ EMPLOYEES : ""
    DEPARTMENTS ||--o{ EMPLOYEES : ""

    INGREDIENT {
        int ingredient_id PK
        string name
        string unit
        decimal cost_per_unit
        string allergen_flag
    }
    BATCH {
        int batch_id PK
        int ingredient_id FK
        date received_date
        date expiry_date
        decimal quantity_current
    }
    PRODUCT {
        int product_id PK
        string name
        string category
        decimal price
    }
    RECIPE {
        int recipe_id PK
        int product_id FK
        decimal version_no
        int yield_units
    }
    RECIPEITEM {
        int recipe_id PK
        int ingredient_id PK
        decimal quantity
        string unit
    }
    PRODUCTION {
        int production_id PK
        int product_id FK
        int recipe_id FK
        int station_id FK
        int shift_id FK
        int leader_employee_id FK
        date bake_date
        decimal quantity_output
    }
    STATION {
        int station_id PK
        string name
        string type
    }
    SHIFT {
        int shift_id PK
        date shift_date
        int start_hour
        int end_hour
        string shift_type
    }
    ASSIGNMENT {
        int assignment_id PK
        int employee_id FK
        int shift_id FK
        int station_id FK
        string task_name
    }
    EMPLOYEES {
        int employee_id PK
        string first_name
        string last_name
        string role
        int job_id FK
        int department_id FK
    }
    JOBS {
        int job_id PK
        string job_title
        decimal base_salary
    }
    DEPARTMENTS {
        int department_id PK
        string department_name
        int manager_id FK
    }
    SALARIES {
        int salary_id PK
        int employee_id FK
        date pay_date
        decimal bonus
        decimal total_salary
    }
    ATTENDANCE {
        int attendance_id PK
        int employee_id FK
        int shift_id FK
        date work_date
        decimal hours_worked
    }
    LEAVES {
        int leave_id PK
        int employee_id FK
        date start_date
        date end_date
        string status
    }
```

Data integrity is enforced in the database itself, for example: units restricted to `kg / g / L / mL / pcs`, `expiry_date >= received_date`, positive prices and quantities, a unique `(product_id, version_no)` per recipe, and a view that returns the latest recipe version of each product.

### Example query – shift profitability

The query combines both databases: revenue comes from kitchen production, labor cost from HR attendance and job rates.

```sql
SELECT s.shift_id, s.shift_date,
       ROUND(COALESCE(r.total_revenue, 0), 2)    AS total_revenue,
       ROUND(COALESCE(l.total_labor_cost, 0), 2) AS total_labor_cost,
       ROUND(COALESCE(r.total_revenue, 0) - COALESCE(l.total_labor_cost, 0), 2) AS profit
FROM shift s
LEFT JOIN (SELECT pr.shift_id, SUM(pr.quantity_output * p.price) AS total_revenue
           FROM production pr JOIN product p ON p.product_id = pr.product_id
           GROUP BY pr.shift_id) r ON r.shift_id = s.shift_id
LEFT JOIN (SELECT a.shift_id, SUM(a.hours_worked * j.base_salary) AS total_labor_cost
           FROM attendance a
           JOIN employees e ON e.employee_id = a.employee_id
           JOIN jobs j      ON j.job_id = e.job_id
           GROUP BY a.shift_id) l ON l.shift_id = s.shift_id
ORDER BY s.shift_date, s.shift_id;
```

More queries (inventory usage, station revenue, productivity ranking, overtime by station and shift type, and more) are in [sql/03_queries.sql](sql/03_queries.sql) and [sql/05_queries_after_integration.sql](sql/05_queries_after_integration.sql).

## Running it locally

Requirements: Windows, [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0) and [PostgreSQL](https://www.postgresql.org/download/windows/) (default install path: `C:\Program Files\PostgreSQL\17`).

```powershell
# 1. Create and load the database (asks once for your local "postgres" password)
powershell -ExecutionPolicy Bypass -File .\database_setup\setup_local_db.ps1

# 2. Run the app
dotnet run --project .\gui\BakeryManagementSystem
```

Log in with any employee ID from **1** to **30**.

The setup script creates a local database `bakery_db` with its own login. To connect to a different server, set the `BAKERY_DB_CONNECTION` environment variable to an Npgsql connection string.

## Project structure

```
gui/               WPF client (C#, XAML)
database_setup/    one-step local setup: schema, data, sample data, PowerShell script
sql/               schema versions, queries and the integration script
data/              INSERT scripts with the original project data
other_team_sql/    the HR team's schema and queries (before integration)
helper_sql/        full schema dump and helper queries
docs/screenshots/  screenshots used in this README
```

## Data

The kitchen data in `data/` was written for the project. Prices, ingredient costs, recipe items and HR records (salaries, attendance) are generated sample data, created by [database_setup/03_supplement.sql](database_setup/03_supplement.sql).

## Team

A team project for the database course. The database design, SQL queries and the integration with the HR database were done together as a team.

**My part:** I designed and built the WPF desktop client on my own. That includes the screens, the database access layer and the reports module.

Full project report (Hebrew): [kitchen_management_report.pdf](kitchen_management_report.pdf) · [Google Docs](https://docs.google.com/document/d/14v9-CpLOJKzjAFWtsofPrSddgt-QLxyVV5y_RvnvgoM/edit?usp=sharing)
