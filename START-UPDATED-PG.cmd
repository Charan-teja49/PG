@echo off
setlocal
cd /d "%~dp0"
title Updated PG Hostel Management
set "PG_VITE_REFRESH="
if /I "%~1"=="--refresh-cache" set "PG_VITE_REFRESH=--force"

where code >nul 2>nul
if not errorlevel 1 call code "%CD%"

where node >nul 2>nul
if errorlevel 1 goto missing_node
where npx >nul 2>nul
if errorlevel 1 goto missing_node

node -e "const v=Number(process.versions.node.split('.')[0]); if(v!==22 && v!==24){console.error('This project uses Node.js 22 or 24. Current version: '+process.version); process.exit(1)}"
if errorlevel 1 goto failed

if not exist ".env.local" copy /y ".env.example" ".env.local" >nul
node "scripts\check-local-settings.mjs"
if errorlevel 1 goto configure

echo Installing the versions recorded in the project lockfile...
call npx.cmd --yes pnpm@10.30.3 install --frozen-lockfile
if errorlevel 1 goto failed

echo Starting PG at http://127.0.0.1:5174
echo Leave this window open. Press Ctrl+C here to stop the app.
if defined PG_VITE_REFRESH echo Refreshing the local development cache...
call npx.cmd --yes pnpm@10.30.3 dev --host 127.0.0.1 --port 5174 --strictPort --open %PG_VITE_REFRESH%
if errorlevel 1 goto failed
exit /b 0

:configure
echo.
echo Set your Supabase project URL and public publishable or anon key in .env.local.
echo Save that file, then run START-UPDATED-PG.cmd again.
start "" notepad.exe "%CD%\.env.local"
pause
exit /b 1

:missing_node
echo Install Node.js 22 or 24 with npm, then run START-UPDATED-PG.cmd again.
echo If Node is already installed, close this window and open a new terminal.

:failed
echo.
echo PG could not start. Keep the error above or send a screenshot for diagnosis.
pause
exit /b 1
