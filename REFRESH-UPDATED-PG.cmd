@echo off
setlocal
cd /d "%~dp0"
title Refresh Updated PG

echo First stop PG in its existing terminal with Ctrl+C.
echo This restarts the updated app with a fresh development cache.
echo Keep the new terminal open while using the website.
echo After the site opens, press Ctrl+Shift+R once in the browser.
pause
call "%~dp0START-UPDATED-PG.cmd" --refresh-cache
exit /b %errorlevel%
