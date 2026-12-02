# =============================================================================
# Proyecto     : InventarioPro
# Archivo      : aws/terraform/main.tf
# Autor        : Jesus Duarte
# Fecha        : 2026-12-01
# Descripcion  : (Opcional) Infraestructura como codigo (IaC) con Terraform.
#                Crea el bucket de S3 en LocalStack. Con quitar el bloque
#                "endpoints" y usar credenciales reales, el MISMO archivo
#                crearia el bucket en AWS de verdad.
# Uso (desde la carpeta aws/terraform):
#   terraform init
#   terraform apply
# =============================================================================

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Proveedor AWS apuntando a LocalStack (gratis, en la PC).
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"   # llaves falsas, solo LocalStack
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    s3 = "http://localhost:4566"
  }
}

# Bucket donde la API guarda las imagenes de los productos.
resource "aws_s3_bucket" "imagenes" {
  bucket = "inventariopro-imagenes-tf"
}

output "bucket" {
  value = aws_s3_bucket.imagenes.bucket
}
