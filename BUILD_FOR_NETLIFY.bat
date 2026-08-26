@echo off
title Build NurseFlow for Netlify
cd /d "%~dp0"
where node >nul 2>nul || (echo Node.js LTS is required.& pause & exit /b 1)
if not exist node_modules call npm install
call npm run build
if errorlevel 1 (echo Build failed.& pause & exit /b 1)
echo Build complete. Output: dist
pause
