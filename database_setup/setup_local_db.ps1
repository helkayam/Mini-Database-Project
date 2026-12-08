# Creates (or recreates) the local PostgreSQL database for the Bakery Management System.
# Run from PowerShell:  .\database_setup\setup_local_db.ps1
# You will be asked once for the password of the local "postgres" superuser.
#
# It creates a dedicated local test login "bakery_app" and a database "bakery_db",
# then loads the schema, the project data and supplementary sample data.
# The same test credentials are used by gui\BakeryManagementSystem\DatabaseHelper.cs.

param(
    [string]$PsqlPath = "C:\Program Files\PostgreSQL\17\bin\psql.exe",
    [switch]$SkipAdmin   # skip creating role/database (they already exist)
)

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$AppUser = "bakery_app"
$AppPassword = "7sqTt-tvoQsjkdiEs37BRFeS"   # local test password only
$Db = "bakery_db"
$env:PGCLIENTENCODING = "UTF8"

if (-not (Test-Path $PsqlPath)) { throw "psql not found at $PsqlPath" }

if (-not $SkipAdmin) {
    Write-Host "== Creating role '$AppUser' and database '$Db' (enter the postgres password) ==" -ForegroundColor Cyan
    $adminSql = @"
DO `$`$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '$AppUser') THEN
    CREATE ROLE $AppUser LOGIN PASSWORD '$AppPassword';
  ELSE
    ALTER ROLE $AppUser LOGIN PASSWORD '$AppPassword';
  END IF;
END
`$`$;
DROP DATABASE IF EXISTS $Db WITH (FORCE);
CREATE DATABASE $Db OWNER $AppUser ENCODING 'UTF8' TEMPLATE template0;
"@
    $adminSql | & $PsqlPath -h localhost -U postgres -d postgres -v ON_ERROR_STOP=1 -q
    if ($LASTEXITCODE -ne 0) { throw "Creating role/database failed." }
}

$env:PGPASSWORD = $AppPassword
foreach ($f in "01_schema.sql", "02_data.sql", "03_supplement.sql") {
    Write-Host "== Running $f ==" -ForegroundColor Cyan
    & $PsqlPath -h localhost -U $AppUser -d $Db -v ON_ERROR_STOP=1 -q -f (Join-Path $here $f) | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "$f failed." }
}
Remove-Item Env:PGPASSWORD

Write-Host "Done. Database '$Db' is ready on localhost:5432." -ForegroundColor Green
