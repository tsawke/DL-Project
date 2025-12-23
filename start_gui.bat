@echo off
REM ===========================================================================
REM GUI Launcher
REM ===========================================================================
REM Starts a local Python HTTP server to host the Web Serial GUI.
REM Opens the default browser to localhost:8080.
REM ===========================================================================

echo Starting Matrix Calculator UI...
echo.
echo Starting Local Server on port 8080...
echo.
cd gui

REM Start server in background and open browser after delay
start "MatrixCalcServer" python -m http.server 8080

REM Wait 2 seconds for server to start
timeout /t 2 /nobreak > nul

echo Opening browser...
start http://localhost:8080/index.html

echo.
echo Server is running. Close the "MatrixCalcServer" window to stop.
echo Press any key to stop the server...
pause > nul
taskkill /fi "WindowTitle eq MatrixCalcServer*" /f > nul 2>&1
