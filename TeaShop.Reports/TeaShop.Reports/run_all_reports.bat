@echo off
cd /d "%~dp0"
if not exist TeaShopReports.jar call build.bat
if not exist TeaShopReports.jar exit /b 1
java -Djava.library.path=lib -jar TeaShopReports.jar all %*
