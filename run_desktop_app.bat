@echo off
title Jerseytude Bill Generator
cd /d "%~dp0"

echo Starting Jerseytude Bill Generator...

:: Check if server is already responding on port 8080
powershell -Command "try { $r = [System.Net.WebRequest]::Create('http://127.0.0.1:8080'); $r.Timeout = 800; $res = $r.GetResponse(); $res.Close(); exit 0 } catch { exit 1 }"
if %ERRORLEVEL% NEQ 0 (
    echo Starting application engine...
    start /b "" cmd /c "node server.js"
    
    :: Wait until port 8080 becomes available (typically < 0.5s)
    echo Connecting...
    powershell -Command "$timeout = 10; $start = [DateTime]::Now; while (([DateTime]::Now - $start).TotalSeconds -lt $timeout) { try { $r = [System.Net.WebRequest]::Create('http://127.0.0.1:8080'); $r.Timeout = 500; $res = $r.GetResponse(); $res.Close(); exit 0 } catch { Start-Sleep -Milliseconds 200 } }; exit 1"
)

:: Launch in native application mode
if exist "C:\Program Files\Google\Chrome\Application\chrome.exe" (
    start "" "C:\Program Files\Google\Chrome\Application\chrome.exe" --app="http://127.0.0.1:8080"
) else if exist "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" (
    start "" "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --app="http://127.0.0.1:8080"
) else (
    start http://127.0.0.1:8080
)

exit
