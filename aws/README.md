<!--
  Proyecto : InventarioPro
  Archivo  : aws/README.md
  Autor    : Jesus Duarte
-->
# AWS en InventarioPro (Floci)

## ¿Qué es Floci?

[Floci](https://floci.io/aws/) es un contenedor de Docker, con licencia MIT, que
**imita los servicios de AWS** en tu PC. Reemplaza a LocalStack: desde marzo de
2026 la imagen comunitaria de LocalStack pide una cuenta y un
`LOCALSTACK_AUTH_TOKEN`. Floci no pide ni cuenta ni token.

La API habla con él igual que con AWS real (mismo SDK `AWSSDK.S3`, mismas
llamadas `PutObject`, `PutBucket`). Solo cambia **la URL**. Escucha en el
puerto **4566** y acepta las credenciales de prueba `test` / `test`.

| Ambiente | Variable `S3__ServiceUrl` | Costo |
|---|---|---|
| Docker Compose | `http://floci:4566` | Gratis |
| Kubernetes local | `http://floci:4566` | Gratis |
| AWS real | *(vacía)* → usa `RegionEndpoint` | Pago por uso |

La imagen es `floci/floci:latest`. El bucket no lo crea un hook de LocalStack
(`awslocal` en `/etc/localstack/init`): lo crea el contenedor de un solo uso
`s3-init` (`amazon/aws-cli`) con `--endpoint-url`.

## ¿Qué servicio de AWS usamos?

**Amazon S3** (Simple Storage Service): guarda archivos (objetos) dentro de un
"bucket". Aquí guardamos las **imágenes de los productos** en el bucket
`inventariopro-imagenes`. La base de datos solo guarda la **URL** (`Producto.ImagenUrl`).

Flujo de subida de imagen:

1. Angular envía el archivo (`FormData`) a `POST /api/productos/{id}/imagen`.
2. La API valida que sea imagen y < 5 MB.
3. La API llama `PutObjectAsync` → el archivo queda en S3 (Floci).
4. La API guarda la URL con el procedimiento `usp_Producto_ActualizarImagen`.
5. Angular muestra la imagen con `<img [src]="p.imagenUrl">`.

## Archivos de esta carpeta

| Archivo | Para qué sirve |
|---|---|
| `init-s3.sh` | Lo corre `s3-init` al arrancar: crea el bucket con `aws --endpoint-url`. |
| `crear-bucket.ps1` | (Opcional) Mismo trabajo desde PowerShell con el AWS CLI. |
| `terraform/main.tf` | (Opcional) El bucket como "infraestructura como código". |

Ver lo que hay en el bucket (con el AWS CLI en tu PC, y el stack levantado):

```powershell
$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test"
$env:AWS_DEFAULT_REGION = "us-east-1"
aws --endpoint-url http://localhost:4566 s3 ls s3://inventariopro-imagenes --recursive
```

O, sin instalar nada, con el mismo contenedor que crea el bucket:

```powershell
docker compose run --rm --no-deps --entrypoint aws s3-init --endpoint-url http://floci:4566 s3 ls s3://inventariopro-imagenes --recursive
```

## ¿Cómo se desplegaría en AWS real? (solo explicación, no hace falta pagar)

1. **ECR** (Elastic Container Registry): subir las 3 imágenes
   (`inventariopro-backend`, `inventariopro-frontend`, `inventariopro-db-init`).
   ```text
   aws ecr create-repository --repository-name inventariopro-backend
   docker tag inventariopro-backend:1.0 <cuenta>.dkr.ecr.us-east-1.amazonaws.com/inventariopro-backend:1.0
   docker push <cuenta>.dkr.ecr.us-east-1.amazonaws.com/inventariopro-backend:1.0
   ```
2. **Base de datos**: en vez de un contenedor, usar **Amazon RDS for SQL Server**
   (servicio administrado: copias de seguridad y parches automáticos). Los
   mismos scripts `database/*.sql` crean las tablas y procedimientos.
3. **Ejecutar los contenedores**, dos opciones:
   - **EKS** (Kubernetes administrado): se reutilizan casi los mismos YAML de
     `k8s/`, cambiando la imagen a la de ECR y el `Service` del frontend a
     `LoadBalancer` (o un Ingress con AWS Load Balancer Controller).
   - **ECS Fargate** (más simple): una "Task Definition" por contenedor, sin
     administrar servidores.
4. **S3 real**: dejar `S3__ServiceUrl` vacío y dar permisos a la API con un
   **rol IAM** (sin llaves escritas en el código). `S3__PublicUrl` sería
   `https://inventariopro-imagenes.s3.amazonaws.com` o un **CloudFront**.
5. **Secretos**: la contraseña de la base iría en **AWS Secrets Manager**.
6. **CI/CD** (opcional): GitHub Actions construye las imágenes, las sube a ECR
   y actualiza EKS/ECS en cada push a `main`.

Diagrama de la versión en la nube:

```mermaid
flowchart LR
    U[Usuario] --> ALB[Application Load Balancer]
    ALB --> FE[Frontend nginx<br/>EKS o ECS]
    FE --> BE[API .NET<br/>EKS o ECS]
    BE --> RDS[(Amazon RDS<br/>SQL Server)]
    BE --> S3[(Amazon S3<br/>imagenes)]
    ECR[(Amazon ECR)] -. imagenes Docker .-> FE
    ECR -. imagenes Docker .-> BE
```
