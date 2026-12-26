@echo off
cd /d "%~dp0"
if not exist TeaShopReports.jar call build.bat
if not exist TeaShopReports.jar exit /b 1
java --enable-native-access=ALL-UNNAMED -Djava.library.path=lib -jar TeaShopReports.jar %*
