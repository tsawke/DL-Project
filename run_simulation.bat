@echo off
echo Starting Matrix Calculator Simulation in GUI...

REM ================================================================
REM CONFIGURATION (Matches build.bat)
REM ================================================================
set "VIVADO_BIN=G:\Xilinx\Vivado\2024.2\bin"

REM Add to PATH for this session
set "PATH=%VIVADO_BIN%;%PATH%"

set "VIVADO_BAT=%VIVADO_BIN%\vivado.bat"

if not exist "%VIVADO_BAT%" (
    echo.
    echo ERROR: Could not find vivado.bat at:
    echo %VIVADO_BAT%
    echo.
    echo Please edit this file and verify the VIVADO_BIN path.
    pause
    exit /b 1
)

echo Launching Vivado...
call "%VIVADO_BAT%" -mode gui -source run_sim_main.tcl

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo Vivado exited with error.
    pause
)
