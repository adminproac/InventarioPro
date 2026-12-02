#!/bin/bash
# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : aws/init-s3.sh
# Autor        : Jesus Duarte
# Fecha        : 2026-12-01
# Descripcion  : LocalStack ejecuta este script automaticamente cuando esta
#                listo (carpeta /etc/localstack/init/ready.d). Crea el bucket
#                de S3 donde se guardan las imagenes de los productos.
#                "awslocal" es el mismo comando "aws" pero apuntando a LocalStack.
#                Nota: si este script no corre, la API igual crea el bucket la
#                primera vez que se sube una imagen.
# =============================================================================
BUCKET=inventariopro-imagenes

echo "Creando bucket s3://$BUCKET ..."
awslocal s3 mb "s3://$BUCKET" || echo "El bucket ya existe."
awslocal s3 ls
