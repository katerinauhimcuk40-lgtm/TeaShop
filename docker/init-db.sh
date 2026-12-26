#!/bin/bash
set -e
run() { /opt/mssql-tools18/bin/sqlcmd -S db -U sa -P "$MSSQL_SA_PASSWORD" -C -b -I -f 65001 "$@"; }

# Процедури створюються останніми: якщо вони є, базу вже повністю налаштовано
ready=$(run -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name='TeaShop_Main' AND OBJECT_ID('TeaShop_Main.dbo.usp_AddPurchase') IS NOT NULL")
if [ "$(echo "$ready" | tr -d '[:space:]')" = "1" ]; then exit 0; fi

for f in /sql/01_* /sql/03_* /sql/06_*; do run -i "$f"; done
