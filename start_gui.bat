@echo off
echo Starting Matrix Calculator UI...
echo Please ensure Python is installed and in your PATH.
echo.
echo Opening browser...
start http://localhost:8000/index.html
echo.
echo Starting Local Server...
cd gui
python -m http.server 8000
pause
