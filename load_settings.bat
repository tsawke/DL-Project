@echo off
REM ===========================================================================
REM Settings Loader
REM ===========================================================================
REM Parses 'settings.json' and exports configuration as environment variables.
REM Used by other scripts to locate Vivado and project paths.
REM ===========================================================================

REM Get the directory of this script
set "SCRIPT_DIR=%~dp0"
set "SETTINGS_FILE=%SCRIPT_DIR%settings.json"

REM Check if settings.json exists
if not exist "%SETTINGS_FILE%" (
    echo [ERROR] settings.json not found at %SETTINGS_FILE%
    echo Please create settings.json with your configuration.
    exit /b 1
)

REM ---------------------------------------------------------------------------
REM JSON Parsing (PowerShell)
REM ---------------------------------------------------------------------------
REM Use PowerShell to parse JSON and extract values
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).vivado.vivado_bat"`) do set "VIVADO_BAT=%%i"
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).vivado.bin_path"`) do set "VIVADO_BIN=%%i"
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).vivado.install_path"`) do set "VIVADO_INSTALL=%%i"
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).project.bitstream_path"`) do set "BIT_FILE=%%i"
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).project.led_test_bitstream_path"`) do set "LED_BIT_FILE=%%i"
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).board.part"`) do set "BOARD_PART=%%i"
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).serial.default_port"`) do set "SERIAL_PORT=%%i"
for /f "usebackq tokens=*" %%i in (`powershell -NoProfile -Command "(Get-Content -Raw -Path '%SETTINGS_FILE%' | ConvertFrom-Json).serial.baud_rate"`) do set "SERIAL_BAUD=%%i"

REM Verify VIVADO_BAT was loaded
if "%VIVADO_BAT%"=="" (
    echo [ERROR] Failed to parse settings.json
    echo [DEBUG] Settings file: %SETTINGS_FILE%
    exit /b 1
)

exit /b 0
