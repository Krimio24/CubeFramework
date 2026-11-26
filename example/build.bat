@echo off
cd /d "%~dp0"
haxe app.hxml || exit /b 1
haxe host.hxml || exit /b 1
copy /Y index.html export\index.html >nul || exit /b 1
copy /Y export\host\Host.exe export\Host.exe >nul || exit /b 1
echo Listo: export\Host.exe
