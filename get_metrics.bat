@echo off
REM ===========================================================================
REM Get Project Metrics (Cycles, Clock, Resources)
REM ===========================================================================

call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 exit /b 1

echo [INFO] Extracting Project Metrics...
"%VIVADO_BAT%" -mode batch -source tcl\get_metrics.tcl -notrace
echo.
echo [RESULT] Metric Extraction Complete.
echo Check "metrics_report.txt" for details.
type metrics_report.txt
pause
