@echo off
REM Nursing Duty Management System MySQL Backup - Windows / XAMPP
REM Edit MYSQLDUMP path and password when needed.

set MYSQLDUMP=C:\xampp\mysql\bin\mysqldump.exe
set DB_NAME=nursing_duty_management
set DB_USER=root
set DB_PASS=
set BACKUP_DIR=%~dp0..\storage\backups

if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

for /f "tokens=1-4 delims=/ " %%a in ('date /t') do set TODAY=%%d%%b%%c
for /f "tokens=1-2 delims=: " %%a in ('time /t') do set NOW=%%a%%b
set FILE=%BACKUP_DIR%\nursing-duty-backup-%TODAY%-%NOW%.sql

if "%DB_PASS%"=="" (
  "%MYSQLDUMP%" -u %DB_USER% --single-transaction --routines --triggers %DB_NAME% > "%FILE%"
) else (
  "%MYSQLDUMP%" -u %DB_USER% -p%DB_PASS% --single-transaction --routines --triggers %DB_NAME% > "%FILE%"
)

echo Backup saved to %FILE%
