@echo off
REM Build and Program Script for Ego1 Board
REM This script runs synthesis, implementation, and generates bitstream

echo =====================================================
echo   Matrix Calculator - Build for Ego1 Board
echo =====================================================
echo.

REM Set Vivado path (modify if needed)
set VIVADO_BIN=G:\Xilinx\Vivado\2024.2\bin\vivado.bat

REM Check if Vivado exists
if not exist "%VIVADO_BIN%" (
    echo [ERROR] Vivado not found at %VIVADO_BIN%
    echo Please modify VIVADO_BIN in this script to point to your Vivado installation.
    pause
    exit /b 1
)

echo [INFO] Starting Vivado build process...
echo [INFO] This may take 5-15 minutes depending on your system.
echo.

REM Run build in batch mode
"%VIVADO_BIN%" -mode batch -source build.tcl -log build_log.txt -journal build_journal.jou

echo.
echo =====================================================
echo   Build Complete!
echo =====================================================
echo.
echo Output files:
echo   - Bitstream: vivado_project\matrix_calc_proj.runs\impl_1\matrix_calc_top.bit
echo   - Synthesis Report: synthesis_utilization.rst
echo   - Implementation Report: implementation_utilization.rst
echo   - Timing Report: timing_summary.rst
echo.
echo To program the FPGA:
echo   1. Connect Ego1 board via USB
echo   2. Open Vivado Hardware Manager
echo   3. Open target -> Auto Connect
echo   4. Program device with the .bit file
echo.
pause
