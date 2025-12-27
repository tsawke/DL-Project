@echo off
REM ===========================================================================
REM Generate Utilization Report
REM Parses implementation_utilization.rst and metrics_report.txt
REM ===========================================================================

echo [INFO] Generating Utilization Report...
python "%~dp0generate_utilization_report.py"

echo.
echo [RESULT] Report Generation Complete.
echo Check "utilization_report.txt" for details.
pause
