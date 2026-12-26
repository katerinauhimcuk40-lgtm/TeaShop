# TeaShop.Reports: генератор звітів (Java)

Читає БД №2 (TeaShop\_Reports), формує HTML-звіти й відкриває їх у браузері.
Друк: кнопка «Друкувати» на сторінці звіту (або Ctrl+P).

## Підготовка (один раз)

1. Встановити JDK 17 або новіший (наприклад, Eclipse Temurin). Перевірка: `java -version` і `javac -version`.
2. Завантажити Microsoft JDBC Driver for SQL Server (zip) зі сторінки
https://learn.microsoft.com/en-us/sql/connect/jdbc/download-microsoft-jdbc-driver-for-sql-server
3. З архіву скопіювати в папку `lib` цього проєкту:

   * один файл `mssql-jdbc-<версія>.jre11.jar` (лише один jar);
   * файл `mssql-jdbc\\\_auth-<версія>.x64.dll` з підпапки `auth\\\\x64` (потрібен для Windows-автентифікації).
4. У SQL Server виконати скрипти: 02\_install\_TeaShop\_Reports.sql, потім 04\_import\_Main\_to\_Reports.sql
(БД TeaShop\_Main має бути створена й заповнена скриптами 01 і 03).
5. За потреби змінити `config.properties` (адреса сервера, логін).

## Збирання й запуск

&#x20;   build.bat               створює TeaShopReports.jar
run\_reports.bat         меню: вибір звіту 1-4 або A (усі)
run\_reports.bat 2       один звіт одразу
run\_reports.bat 4 --from 2026-11-01 --to 2026-11-15
run\_all\_reports.bat     усі чотири звіти
(параметр --no-open: лише створити файли, без відкриття браузера)



Готові файли лежать у папці `output` (report1.html ... report4.html).

## Структура

&#x20;   src/teashop/reports/Main.java        запуск, меню, підключення, відкриття браузера
src/teashop/reports/Reports.java     назви, описи та SQL-запити чотирьох звітів
src/teashop/reports/HtmlWriter.java  побудова HTML-сторінки
config.properties                    рядок підключення, папка виводу, період за замовчуванням

