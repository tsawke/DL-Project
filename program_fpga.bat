@echo off
REM ===========================================================================
REM FPGA Programming Script
REM ===========================================================================
REM Loads the generated bitstream onto the EGO1 (Artix-7) FPGA board.
REM Requires the BIT_FILE to handle device configuration.
REM ===========================================================================
echo.
echo =====================================================
echo   Matrix Calculator - Program Ego1 FPGA
echo =====================================================
echo.

REM Load settings from settings.json
call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to load settings
    pause
    exit /b 1
)

REM Check if Vivado exists
if not exist "%VIVADO_BAT%" (
    echo [ERROR] Vivado not found at %VIVADO_BAT%
    echo Please modify vivado.vivado_bat in settings.json.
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

echo [INFO] Using Vivado: %VIVADO_BAT%
echo [INFO] Found bitstream: %BIT_FILE%
echo [INFO] Connecting to Ego1 board and programming...
echo.

REM ---------------------------------------------------------------------------
REM Execute Vivado Hardware Manager
REM ---------------------------------------------------------------------------
"%VIVADO_BAT%"call vivado -mode batch -source tcl\program_fpga.tcl -notrace -log program_log.txt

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
