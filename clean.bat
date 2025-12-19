@echo off
echo Killing stalled Vivado processes...
taskkill /F /IM vivado.exe /T 2>NUL
taskkill /F /IM xsimk.exe /T 2>NUL
taskkill /F /IM xelab.exe /T 2>NUL
taskkill /F /IM xvlog.exe /T 2>NUL

echo Waiting for processes to exit...
timeout /t 3 /nobreak >NUL

echo Cleaning Vivado temporary files...
rmdir /s /q .Xil 2>NUL
rmdir /s /q .sim 2>NUL
rmdir /s /q .cache 2>NUL
rmdir /s /q .ip_user_files 2>NUL
rmdir /s /q vivado_project 2>NUL
rmdir /s /q vivado_sim_setup 2>NUL

del /f /q *.jou 2>NUL
del /f /q *.log 2>NUL
del /f /q *.str 2>NUL
del /f /q *.pb 2>NUL
del /f /q *.wdb 2>NUL
del /f /q *.backup.log 2>NUL
del /f /q *.backup.jou 2>NUL

echo Cleanup complete. Now you can run run_simulation.bat.
pause
