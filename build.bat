@echo off
setlocal
echo Starting Vivado Synthesis Build...

REM ================================================================
REM USER CONFIGURATION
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
    echo Please verify your installation path.
    pause
    exit /b 1
)

echo Found Vivado. Running build script...
call "%VIVADO_BAT%" -mode batch -source build.tcl

echo.
echo Build script finished.
pause
