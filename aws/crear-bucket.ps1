# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : aws/crear-bucket.ps1
# Autor        : Jesus Duarte
# Fecha        : 2026-12-01
# Descripcion  : (Opcional) Crea y revisa el bucket de S3 en LocalStack desde
#                Windows PowerShell usando el AWS CLI oficial.
#                Requiere: AWS CLI v2 instalado y LocalStack corriendo.
#                Uso:  .\aws\crear-bucket.ps1
# =============================================================================

# LocalStack acepta cualquier llave; usamos "test" (NO son llaves reales).
$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"
$env:AWS_DEFAULT_REGION = "us-east-1"

# --endpoint-url hace que el comando vaya a LocalStack y no a la nube real.
$endpoint = "http://localhost:4566"
$bucket = "inventariopro-imagenes"

aws --endpoint-url $endpoint s3 mb "s3://$bucket"
aws --endpoint-url $endpoint s3 ls
aws --endpoint-url $endpoint s3 ls "s3://$bucket" --recursive
