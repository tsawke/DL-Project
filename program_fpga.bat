@echo off
REM =====================================================
REM   Program FPGA - Ego1 Board
REM =====================================================
echo.
echo =====================================================
echo   Matrix Calculator - Program Ego1 FPGA
echo =====================================================
echo.

REM Set Vivado path
set VIVADO_BIN=G:\Xilinx\Vivado\2024.2\bin\vivado.bat

REM Bitstream file path
set BIT_FILE=vivado_project\matrix_calc_proj.runs\impl_1\matrix_calc_top.bit

REM Check if Vivado exists
if not exist "%VIVADO_BIN%" (
    echo [ERROR] Vivado not found at %VIVADO_BIN%
    echo Please modify VIVADO_BIN in this script.
    pause
    exit /b 1
)

REM Check if bitstream exists
if not exist "%BIT_FILE%" (
    echo [ERROR] Bitstream file not found!
    echo Expected: %BIT_FILE%
    echo.
    echo Please run build.bat first to generate the bitstream.
    pause
    exit /b 1
)

echo [INFO] Found bitstream: %BIT_FILE%
echo [INFO] Connecting to Ego1 board and programming...
echo.

REM Run Vivado with programming TCL script
"%VIVADO_BIN%" -mode batch -source program_fpga.tcl -log program_log.txt

if %ERRORLEVEL% EQU 0 (
    echo.
    echo =====================================================
    echo   Programming Complete!
    echo =====================================================
    echo.
    echo The FPGA has been programmed successfully.
    echo You can now test the Matrix Calculator.
) else (
    echo.
    echo [ERROR] Programming failed. Check program_log.txt for details.
)

pause
