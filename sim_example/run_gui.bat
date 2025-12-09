@echo off
echo Starting Vivado Simulation...

REM ================================================================
REM USER CONFIGURATION
REM ================================================================
set "VIVADO_BIN=G:\Xilinx\Vivado\2024.2\bin"

REM Add to PATH for this session (just in case)
set "PATH=%VIVADO_BIN%;%PATH%"

set "VIVADO_BAT=%VIVADO_BIN%\vivado.bat"

if not exist "%VIVADO_BAT%" (
    echo.
    echo ERROR: Could not find vivado.bat at:
    echo %VIVADO_BAT%
    echo.
    echo Please verify your installation path.
    pause
    exit /b 1
)

echo Launching Vivado from: %VIVADO_BAT%
call "%VIVADO_BAT%" -mode gui -source run_sim.tcl

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo Vivado exited with error.
    pause
)
