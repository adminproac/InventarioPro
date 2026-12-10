#!/bin/sh
# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : aws/init-s3.sh
# Autor        : Jesus Duarte
# Fecha        : 2026-12-01
# Descripcion  : Crea el bucket de S3 donde se guardan las imagenes de los
#                productos. Lo ejecuta el contenedor de un solo uso s3-init
#                (imagen amazon/aws-cli), tanto en Docker Compose como en el
#                Job de Kubernetes.
#
#                Antes este script lo corria LocalStack con "awslocal" desde
#                /etc/localstack/init/ready.d. Floci (floci/floci:latest) no
#                trae ese comando, asi que usamos el AWS CLI oficial y
#                --endpoint-url.
#
#                Nota: si este script no corre, la API igual crea el bucket la
#                primera vez que se sube una imagen.
# =============================================================================
set -eu

BUCKET="${BUCKET:-inventariopro-imagenes}"
ENDPOINT="${AWS_ENDPOINT_URL:-http://localhost:4566}"

echo "Esperando a Floci en ${ENDPOINT} ..."
intento=0
until aws --endpoint-url "$ENDPOINT" s3 ls >/dev/null 2>&1; do
  intento=$((intento + 1))
  if [ "$intento" -gt 90 ]; then
    echo "Floci no respondio en ${ENDPOINT}."
    exit 1
  fi
  echo "Floci aun no esta listo (${intento}). Reintento en 2s..."
  sleep 2
done

echo "Creando bucket s3://${BUCKET} ..."
if aws --endpoint-url "$ENDPOINT" s3 mb "s3://${BUCKET}" 2>/tmp/s3-mb.err; then
  echo "Bucket creado."
else
  if grep -q -E 'BucketAlreadyOwnedByYou|BucketAlreadyExists' /tmp/s3-mb.err; then
    echo "El bucket ya existe."
  else
    cat /tmp/s3-mb.err
    exit 1
  fi
fi

aws --endpoint-url "$ENDPOINT" s3 ls
echo "Bucket s3://${BUCKET} listo."
