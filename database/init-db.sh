#!/bin/bash
# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : init-db.sh
# Autor        : Jesus Duarte
# Fecha        : 2026-12-01
# Descripcion  : Corre dentro del contenedor "db-init". Espera a que SQL Server
#                este listo y despues ejecuta, en orden, los scripts 01..04.
#                Lo usan Docker Compose y el Job de Kubernetes.
#
# Variables de entorno que necesita:
#   DB_HOST            -> nombre del servidor (ej. "sqlserver")
#   MSSQL_SA_PASSWORD  -> contrasena del usuario "sa"
# =============================================================================

# -e: si un comando falla, el script se detiene con error.
set -e

# sqlcmd es la herramienta de linea de comandos de SQL Server.
# Viene dentro de la imagen oficial en /opt/mssql-tools18 (o mssql-tools).
SQLCMD=/opt/mssql-tools18/bin/sqlcmd
if [ ! -x "$SQLCMD" ]; then
  SQLCMD=/opt/mssql-tools/bin/sqlcmd
fi

echo "Esperando a SQL Server en $DB_HOST ..."

# Intentamos conectarnos hasta 60 veces (2 segundos entre intentos = 2 min).
# -C = confiar en el certificado del servidor (es local, solo demo).
for i in $(seq 1 60); do
  if $SQLCMD -C -S "$DB_HOST" -U sa -P "$MSSQL_SA_PASSWORD" -Q "SELECT 1" > /dev/null 2>&1; then
    echo "SQL Server listo."
    break
  fi
  echo "Intento $i: SQL Server todavia no responde..."
  sleep 2
done

# Ejecutamos cada script en orden alfabetico (01, 02, 03, 04).
# -b = si el script tiene un error, sqlcmd termina con error.
# -I = activa QUOTED_IDENTIFIER (necesario para la columna calculada Subtotal).
for archivo in /scripts/0*.sql; do
  echo "Ejecutando $archivo ..."
  $SQLCMD -C -S "$DB_HOST" -U sa -P "$MSSQL_SA_PASSWORD" -b -I -i "$archivo"
done

echo "Base de datos InventarioPro lista."
