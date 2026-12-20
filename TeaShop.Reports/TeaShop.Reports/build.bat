@echo off
setlocal
cd /d "%~dp0"

where javac >nul 2>nul
if errorlevel 1 (
    echo ERROR: javac not found. Install JDK 17 or newer and open a new command prompt.
    exit /b 1
)

set DRIVER=
for %%f in (lib\mssql-jdbc-*.jre11.jar) do set DRIVER=%%~nxf
if "%DRIVER%"=="" (
    echo ERROR: put mssql-jdbc-VERSION.jre11.jar into the lib folder.
    echo        The name must end with .jre11.jar, not -javadoc.jar or -sources.jar.
    exit /b 1
)

if exist build rmdir /s /q build
mkdir build

javac -encoding UTF-8 -d build src\teashop\reports\Main.java src\teashop\reports\Reports.java src\teashop\reports\HtmlWriter.java
if errorlevel 1 exit /b 1

> build\manifest.txt echo Main-Class: teashop.reports.Main
>> build\manifest.txt echo Class-Path: lib/%DRIVER%

jar cfm TeaShopReports.jar build\manifest.txt -C build teashop
if errorlevel 1 exit /b 1

echo Built TeaShopReports.jar (driver: %DRIVER%)
