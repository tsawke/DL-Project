@echo off
REM ===========================================================================
REM Project Cleanup Script
REM ===========================================================================
REM Removes all temporary files, logs, and Vivado project directories.
REM Use this to reset the workspace to a clean state.
REM ===========================================================================

echo Killing stalled Vivado processes...
taskkill /F /IM vivado.exe /T 2>NUL
taskkill /F /IM xsimk.exe /T 2>NUL
taskkill /F /IM xelab.exe /T 2>NUL
taskkill /F /IM xvlog.exe /T 2>NUL

echo Waiting for processes to exit...
timeout /t 3 /nobreak >NUL

REM ---------------------------------------------------------------------------
REM Delete Directories
REM ---------------------------------------------------------------------------
echo Cleaning Vivado temporary files...
rmdir /s /q .Xil 2>NUL
rmdir /s /q .sim 2>NUL
rmdir /s /q .cache 2>NUL
rmdir /s /q .ip_user_files 2>NUL
rmdir /s /q vivado_project 2>NUL
rmdir /s /q vivado_sim_setup 2>NUL

REM ---------------------------------------------------------------------------
REM Delete Files
REM ---------------------------------------------------------------------------
del /f /q *.jou 2>NUL
del /f /q *.log 2>NUL
del /f /q *.str 2>NUL
del /f /q *.pb 2>NUL
del /f /q *.wdb 2>NUL
del /f /q *.backup.log 2>NUL
del /f /q *.backup.jou 2>NUL
del /f /q program_log*.txt 2>NUL
del /f /q build_log*.txt 2>NUL
del /f /q synthesis_utilization.rst 2>NUL
del /f /q implementation_utilization.rst 2>NUL
del /f /q timing_summary.rst 2>NUL
del /f /q dfx_runtime.txt 2>NUL

echo Cleanup complete. Now you can run run_simulation.bat.
pause
