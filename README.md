<!--
  Proyecto : InventarioPro
  Archivo  : README.md
  Autor    : Jesus Duarte
  Fecha    : 2026-12-01
-->
# InventarioPro

[![CI/CD](https://github.com/adminproac/InventarioPro/actions/workflows/ci-cd.yml/badge.svg)](https://github.com/adminproac/InventarioPro/actions)

**Sistema de inventario y pedidos** full stack, hecho por **Jesus Duarte**.
Permite administrar categorías, proveedores, productos (con foto), clientes y
órdenes de compra. Todo corre **gratis en tu PC** con Docker, Kubernetes y un
AWS simulado (Floci).

| Capa | Tecnología |
|---|---|
| Frontend | Angular 22 (componentes *standalone*, *signals*) + Bootstrap 5 |
| Backend | C# · ASP.NET Core Web API (.NET 10 LTS) · Dapper · Swagger |
| Base de datos | SQL Server 2022 Express · tablas con PK/FK · procedimientos almacenados |
| Archivos | Amazon S3 (simulado con Floci) · AWSSDK.S3 |
| Contenedores | Docker · Docker Compose · imágenes *multi-stage* |
| Orquestación | Kubernetes (Docker Desktop) · Deployments, Services, PVC, Secret, Job |
| CI/CD | GitHub Actions · imágenes en GitHub Container Registry (`ghcr.io`, equivalente a Amazon ECR) |
| Nube (diseño) | AWS: ECR, EKS/ECS, RDS, S3, Secrets Manager (ver `aws/README.md`) |

![Dashboard](docs/img/dashboard.png)

---

## For recruiters (English)

**InventarioPro** is a full-stack inventory and order-management app I built to
show end-to-end skills:

- **Frontend:** Angular 22 standalone components, signals, template-driven forms, Bootstrap 5, one service per entity.
- **Backend:** ASP.NET Core Web API (.NET 10, C#) with REST controllers, Dapper, Swagger/OpenAPI, CORS, centralized SQL error handling.
- **Database:** SQL Server with 6 normalized tables, primary/foreign keys, CHECK/UNIQUE constraints, a computed column, and **32 stored procedures** for all CRUD. Business rules (stock control, order totals) are handled in transactions.
- **Cloud:** product images are uploaded to **Amazon S3** using the AWS SDK. Locally I use [Floci](https://floci.io/aws/), a free MIT-licensed emulator on port 4566; going to real AWS only takes a config change.
- **DevOps:** Dockerfiles (multi-stage), a one-command `docker compose up --build`, and Kubernetes manifests (Deployments with 2 replicas, Services, PVC, Secret, init Job, health probes).
- **CI/CD:** GitHub Actions builds the images on every push and publishes them to GitHub Container Registry (`ghcr.io`). Kubernetes pulls those images, the same way a company would use Amazon ECR and Amazon EKS.

Run it: install Docker Desktop, then `docker compose up --build` and open http://localhost:8080.

---

## Arquitectura

```mermaid
flowchart LR
    N[Navegador] -->|http://localhost:8080| FE["Frontend<br/>Angular + Bootstrap<br/>(nginx)"]
    FE -->|/api/... proxy| BE["Backend<br/>ASP.NET Core Web API<br/>(C# + Dapper)"]
    BE -->|EXEC usp_...| DB[("SQL Server 2022<br/>InventarioPro")]
    BE -->|PutObject| S3[("Floci<br/>S3: inventariopro-imagenes")]
    N -->|ver imagenes| S3
    INIT["db-init<br/>(sqlcmd)"] -->|01..04.sql| DB
```

Flujo de una petición: **Angular (componente → servicio → HttpClient)** →
**nginx** (`/api` al backend) → **Controller C#** → **Dapper** →
**procedimiento almacenado** → **tablas** → y la respuesta vuelve como JSON.
Explicación completa en [`docs/GUIA-DE-ESTUDIO.md`](docs/GUIA-DE-ESTUDIO.md).

## Estructura de carpetas

```text
InventarioPro/
├── docker-compose.yml        # levanta todo con un comando
├── .env / .env.example       # contraseña DEMO de SQL Server
├── database/                 # scripts SQL + imagen db-init
│   ├── 01-crear-base.sql
│   ├── 02-crear-tablas.sql   # PK, FK, CHECK, UNIQUE
│   ├── 03-procedimientos.sql # CRUD con procedimientos almacenados
│   ├── 04-datos-ejemplo.sql
│   ├── init-db.sh            # espera a SQL Server y corre los scripts
│   └── Dockerfile
├── backend/                  # API C# (.NET 10)
│   ├── Program.cs            # configuración (Swagger, CORS, S3, errores)
│   ├── Controllers/          # un controlador por entidad
│   ├── Models/               # clases = filas de las tablas
│   ├── Datos/ConexionDb.cs   # crea conexiones a SQL Server
│   └── Dockerfile
├── frontend/                 # Angular + Bootstrap
│   ├── src/app/paginas/      # dashboard, categorias, proveedores, productos, clientes, ordenes
│   ├── src/app/servicios/    # un servicio por entidad (HttpClient)
│   ├── src/app/modelos.ts    # interfaces TypeScript
│   ├── nginx.conf            # sirve Angular y hace proxy de /api
│   └── Dockerfile
├── k8s/                      # manifiestos de Kubernetes (00..06); imágenes de ghcr.io
├── aws/                      # Floci, script del bucket, Terraform opcional
├── .github/workflows/ci-cd.yml  # pipeline: construye y sube las imágenes a GHCR
└── docs/
    ├── GUIA-DE-ESTUDIO.md           # cómo funciona todo + preguntas de entrevista
    └── GIT-CICD-PASO-A-PASO.md      # Git, Actions, GHCR y despliegue paso a paso
```

## Puertos y direcciones

| Servicio | Docker Compose | Kubernetes |
|---|---|---|
| Aplicación (Angular) | http://localhost:8080 | http://localhost:30080 |
| API + Swagger | http://localhost:5000/swagger | http://localhost:30500/swagger |
| Floci (S3) | http://localhost:4566 | http://localhost:30566 |
| SQL Server | `localhost,1433` (usuario `sa`) | solo dentro del cluster (ver *port-forward*) |

Contraseña DEMO de `sa`: `Demo_InventarioPro_2026` (archivo `.env`).
**Es solo para la demo local**; en producción iría en un gestor de secretos.

---

## AWS local con Floci

**Floci** ([floci.io/aws](https://floci.io/aws/), código en
[floci-io/floci](https://github.com/floci-io/floci)) es un emulador de AWS con
licencia MIT. En este proyecto imita **Amazon S3** dentro de tu computadora:
escucha en el puerto **4566** y acepta las credenciales de prueba `test` / `test`.

**Por qué reemplazó a LocalStack.** El proyecto usaba LocalStack Community para
no pagar AWS. Desde marzo de 2026 esa imagen pide una cuenta y la variable
`LOCALSTACK_AUTH_TOKEN`. Floci es el reemplazo directo, gratis y sin registro:
misma API, mismo puerto y las mismas variables de entorno que ya entendía
LocalStack. La imagen del contenedor es `floci/floci:latest`.

`docker compose up` levanta el servicio `floci`. Enseguida el contenedor de un
solo uso `s3-init` (imagen `amazon/aws-cli`) ejecuta `aws/init-s3.sh` y crea el
bucket `inventariopro-imagenes`. La API, dentro de Docker, habla con
`http://floci:4566`. El navegador abre las fotos en `http://localhost:4566`.

### Usar el AWS CLI contra Floci

Con el stack en marcha no hace falta instalar Floci aparte. Estas variables
evitan que el comando se vaya a la nube real (las llaves `test` no son de AWS):

```bash
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1
export AWS_REQUEST_CHECKSUM_CALCULATION=when_required
export AWS_RESPONSE_CHECKSUM_VALIDATION=when_required
```

Listar el bucket de la aplicación y subir un archivo de prueba:

```bash
aws --endpoint-url http://localhost:4566 s3 ls
aws --endpoint-url http://localhost:4566 s3 ls s3://inventariopro-imagenes --recursive
aws --endpoint-url http://localhost:4566 s3 cp ./foto.jpg s3://inventariopro-imagenes/prueba.jpg
aws --endpoint-url http://localhost:4566 s3 rm s3://inventariopro-imagenes/prueba.jpg
```

En macOS también puedes instalar el CLI de Floci y apuntar el `aws` normal al
emulador, sin repetir `--endpoint-url` en cada comando:

```bash
brew install floci-io/floci/floci
floci start
eval $(floci env)
aws s3 ls
aws s3 ls s3://inventariopro-imagenes --recursive
```

`floci start` levanta el emulador en tu Mac y `eval $(floci env)` exporta el
endpoint, la región y las credenciales de prueba. Para InventarioPro no hace
falta ese camino: Docker Compose ya publica Floci en
http://localhost:4566. Si usas `floci start` a la vez que Compose, los dos
quieren el puerto 4566; deja solo uno encendido.

En Windows, el script `aws/crear-bucket.ps1` hace el mismo `aws --endpoint-url`.

---

## Requisitos (todo gratis)

1. **Docker Desktop** para Windows (incluye Docker Compose y Kubernetes): https://www.docker.com/products/docker-desktop/
   - Darle al menos **4 GB de RAM** (SQL Server necesita 2 GB).
2. **Git**: https://git-scm.com/download/win
3. **Visual Studio Code**: https://code.visualstudio.com/
4. Opcional, solo para programar sin Docker:
   - **.NET 10 SDK**: https://dotnet.microsoft.com/download/dotnet/10.0
   - **Node.js 24 LTS**: https://nodejs.org/
   - **SQL Server Management Studio (SSMS)**: https://learn.microsoft.com/sql/ssms/download-sql-server-management-studio-ssms o la extensión **SQL Server (mssql)** de VS Code.
   - **AWS CLI v2**: https://aws.amazon.com/cli/ (para `aws/crear-bucket.ps1`)

---

## Opción 1: correr con Docker Compose (recomendado)

Abre **PowerShell** y escribe un comando por línea:

```powershell
cd C:\Personal\Boss\InventarioPro
docker compose up --build
```

La primera vez tarda varios minutos (descarga imágenes). Cuando veas
`Base de datos InventarioPro lista.` y la API arrancó, abre:

- Aplicación: http://localhost:8080
- Swagger: http://localhost:5000/swagger

Para correrlo en segundo plano (sin ocupar la ventana):

```powershell
docker compose up --build -d
docker compose ps
```

### Detener

```powershell
docker compose down
```

Borrar también los datos de SQL Server (empezar de cero):

```powershell
docker compose down -v
```

---

## Pipeline CI/CD (Git + GitHub Actions + GHCR)

El flujo de una empresa, simulado en gratis: tú haces `git push` al repositorio
https://github.com/adminproac/InventarioPro, GitHub Actions construye las 3
imágenes y las sube a `ghcr.io` (equivalente de Amazon ECR), y Kubernetes en tu
PC las descarga (equivalente de Amazon EKS).

La guía numerada, con conceptos y frases de entrevista, está en
[`docs/GIT-CICD-PASO-A-PASO.md`](docs/GIT-CICD-PASO-A-PASO.md).

Estado del pipeline: https://github.com/adminproac/InventarioPro/actions

---

## Opción 2: correr en Kubernetes (Docker Desktop)

Este es el "servidor". Las imágenes ya no se construyen en tu PC: salen de
`ghcr.io`, después de que el pipeline del paso anterior terminó en verde y
tú hiciste públicos los 3 paquetes (solo la primera vez; ver la guía).

1. Docker Desktop → **Settings** → **Kubernetes** → marcar **Enable Kubernetes**
   (tipo de cluster **kubeadm**) → **Apply & restart**. Espera el ícono verde.
2. Detén Compose para liberar memoria y puertos:

```powershell
cd C:\Personal\Boss\InventarioPro
docker compose down
```

3. Aplica los manifiestos (Kubernetes descarga las imágenes de `ghcr.io`) y
   mira cómo arrancan los Pods:

```powershell
kubectl config use-context docker-desktop
kubectl apply -f k8s/
kubectl rollout restart deployment/frontend -n inventariopro
kubectl rollout restart deployment/backend -n inventariopro
kubectl get pods -n inventariopro -w
```

   Espera a que `db-init` quede `Completed` y los demás `Running`, luego
   presiona `Ctrl + C`.

4. Abre:
   - Aplicación: http://localhost:30080
   - Swagger: http://localhost:30500/swagger

Pasos detallados (incluido el primer `git push`): [`docs/GIT-CICD-PASO-A-PASO.md`](docs/GIT-CICD-PASO-A-PASO.md).

Conectarte a SQL Server del cluster desde SSMS (deja esta ventana abierta y usa `localhost,1434`):

```powershell
kubectl port-forward -n inventariopro svc/sqlserver 1434:1433
```

### Detener Kubernetes

```powershell
kubectl delete namespace inventariopro
```

---

## Opción 3: modo desarrollo (sin contenedor para API y Angular)

Útil para cambiar código y ver el resultado al instante.

```powershell
cd C:\Personal\Boss\InventarioPro
docker compose up -d sqlserver db-init floci s3-init
```

En otra ventana (API en http://localhost:5000/swagger):

```powershell
cd C:\Personal\Boss\InventarioPro\backend
dotnet run
```

En otra ventana (Angular en http://localhost:4200; `proxy.conf.json` envía `/api` a la API):

```powershell
cd C:\Personal\Boss\InventarioPro\frontend
npm install
npm start
```

---

## Solución de problemas

| Problema | Qué hacer |
|---|---|
| `port is already allocated` | Otro programa usa el puerto. Ver cuál: `netstat -ano \| findstr :8080`. Cierra ese programa o cambia el puerto izquierdo en `docker-compose.yml` (ej. `"8081:80"`). |
| `sqlserver` se cae al arrancar | Dale más RAM a Docker Desktop (Settings → Resources) y revisa: `docker compose logs sqlserver` |
| `db-init` falla | `docker compose logs db-init`. Si dice login failed, la contraseña de `.env` no cumple la política de SQL Server. Para empezar de cero: `docker compose down -v` |
| La API responde 500 | `docker compose logs backend` |
| No se ven las imágenes | Revisa que Floci esté arriba: `docker compose logs floci` y prueba http://localhost:4566/_floci/health |
| El bucket no existe | `docker compose logs s3-init`. Para crearlo de nuevo: `docker compose up --force-recreate s3-init`. La API también lo crea al subir la primera imagen. |
| Kubernetes: `ErrImageNeverPull` o `ImagePullBackOff` | Las imágenes de `ghcr.io` siguen privadas o el pipeline no ha terminado. Espera el chulito verde en https://github.com/adminproac/InventarioPro/actions y haz público cada paquete (solo la primera vez): https://github.com/users/adminproac/packages/container/inventariopro-frontend/settings (igual para `-backend` y `-database`). Luego `kubectl rollout restart deployment/frontend -n inventariopro` y lo mismo con `deployment/backend`. Detalle en `docs/GIT-CICD-PASO-A-PASO.md`. |
| Kubernetes: ver errores de un Pod | `kubectl get pods -n inventariopro` y `kubectl logs -n inventariopro deploy/backend` |
| Kubernetes: `db-init` en error | `kubectl logs -n inventariopro job/db-init` (normalmente solo esperaba a SQL Server; se reintenta solo) |
| `kubectl` no se reconoce | Cierra y abre PowerShell después de activar Kubernetes en Docker Desktop. |
| Error `\r` en un `.sh` | El archivo quedó con saltos de línea de Windows. `.gitattributes` lo evita; vuelve a clonar o guarda el archivo como **LF** en VS Code. |
| `docker compose up` hace todo pero la página no carga | Espera 1 minuto (SQL Server tarda) y recarga. `docker compose ps` debe mostrar `db-init` como `Exited (0)`. |

---

## Autor

**Jesus Duarte** · Full Stack Developer (Angular · C# .NET · SQL Server · Docker · Kubernetes · AWS) · Atlanta, GA
