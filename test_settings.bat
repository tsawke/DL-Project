@echo off
REM ===========================================================================
REM Configuration Tester
REM ===========================================================================
REM Validates 'settings.json' parsing and environment variable loading.
REM Run this if build scripts fail to find Vivado.
REM ===========================================================================

echo Testing load_settings.bat...
echo.

call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 (
    echo [FAILED] load_settings.bat returned error
    pause
    exit /b 1
)

echo [TEST RESULTS]
echo VIVADO_BAT   = %VIVADO_BAT%
echo VIVADO_BIN   = %VIVADO_BIN%
echo VIVADO_INSTALL = %VIVADO_INSTALL%
echo BIT_FILE     = %BIT_FILE%
echo LED_BIT_FILE = %LED_BIT_FILE%
echo BOARD_PART   = %BOARD_PART%
echo SERIAL_PORT  = %SERIAL_PORT%
echo SERIAL_BAUD  = %SERIAL_BAUD%
echo.

if "%VIVADO_BAT%"=="" (
    echo [FAILED] VIVADO_BAT is empty
) else (
    echo [PASSED] Settings loaded successfully
)

pause
