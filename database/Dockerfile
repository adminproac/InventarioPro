# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : database/Dockerfile
# Autor        : Jesus Duarte
# Descripcion  : Imagen "db-init". Reutiliza la imagen oficial de SQL Server
#                solo porque ya trae la herramienta sqlcmd. NO arranca un
#                servidor: solo ejecuta init-db.sh y termina.
# =============================================================================
FROM mcr.microsoft.com/mssql/server:2022-latest

# Necesitamos root un momento para copiar archivos y dar permisos.
USER root

COPY *.sql /scripts/
COPY init-db.sh /scripts/init-db.sh

# Quitamos saltos de linea de Windows (\r) por si el archivo se edito en Windows,
# y damos permiso de ejecucion.
RUN sed -i 's/\r$//' /scripts/init-db.sh && chmod +x /scripts/init-db.sh

# Volvemos al usuario normal (mas seguro).
USER mssql

ENTRYPOINT ["/bin/bash", "/scripts/init-db.sh"]
