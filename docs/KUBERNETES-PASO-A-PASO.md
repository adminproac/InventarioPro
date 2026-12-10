# InventarioPro en Kubernetes: paso a paso

> Autor: Jesus Duarte
> Entorno: Windows + Docker Desktop (Kubernetes tipo kubeadm, versión 1.36.1)

Esta guía explica qué se hizo para desplegar InventarioPro en Kubernetes, en orden, con el porqué de cada paso.

---

## 1. Conceptos básicos (en una línea cada uno)

| Concepto | Qué es | En este proyecto |
|---|---|---|
| **Cluster** | Conjunto de máquinas que administra Kubernetes. | Una sola máquina: tu PC (Docker Desktop). |
| **Nodo (Node)** | Una máquina del cluster donde corren los contenedores. | `docker-desktop` |
| **Namespace** | Una "carpeta" para separar aplicaciones dentro del cluster. | `inventariopro` |
| **Pod** | Uno o más contenedores que corren juntos. Es la unidad más pequeña. | Un pod por cada copia de sqlserver, backend, frontend, floci. |
| **Deployment** | Regla que dice "mantén siempre N pods de esta imagen". Si uno se cae, crea otro. | sqlserver (1), floci (1), backend (2), frontend (2). |
| **Service** | Nombre y dirección fija para llegar a un grupo de pods. | `sqlserver`, `backend`, `frontend`, `floci`. |
| **Job** | Tarea que corre una vez hasta terminar. | `db-init`: crea tablas, procedimientos y datos. `s3-init`: crea el bucket en Floci. |
| **Secret** | Lugar para guardar datos sensibles (contraseñas). | `inventariopro-secretos`: la contraseña de `sa`. |
| **ConfigMap** | Archivos o configuración no sensible. | `floci-init`: script que crea el bucket S3. |
| **PersistentVolumeClaim (PVC)** | Pedido de disco que no se borra cuando el pod se reinicia. | `sqlserver-datos`: los archivos de la base de datos. |

---

## 2. Problema que tuvimos antes de empezar (y cómo se resolvió)

Al pulsar **Create cluster** en Docker Desktop salía *"Unable to start a cluster"*.

- **Causa:** en el registro de Docker Desktop (`%LOCALAPPDATA%\Docker\log\vm\init.log`) aparecía:
  `kubelet is configured to not run on a host using cgroup v1`.
  WSL estaba en la versión 2.4.11 (kernel 5.15), que usa **cgroup v1**, el sistema antiguo que Linux usa para limitar CPU y memoria. Kubernetes 1.36 ya solo acepta **cgroup v2**.
- **Solución:**
  ```powershell
  wsl --update        # WSL pasó a 3.0.5, kernel 6.18 (cgroup v2)
  wsl --shutdown      # apaga WSL para que tome el kernel nuevo
  ```
  Luego se abrió Docker Desktop otra vez y se creó el cluster (tipo **kubeadm**).
- **Comprobación:**
  ```powershell
  docker info --format "{{.CgroupVersion}}"   # debe decir 2
  ```

**Lección para entrevistas:** "Leí los logs, encontré que el kubelet rechazaba cgroup v1, actualicé el kernel de WSL y el cluster arrancó."

---

## 3. ¿Por qué kubeadm y no kind?

Docker Desktop ofrece dos tipos de cluster:
- **kubeadm:** un solo nodo que **comparte las imágenes de Docker** de tu PC. Las imágenes `inventariopro-*:1.0` que construimos con Docker Compose se pueden usar directamente.
- **kind:** varios nodos, pero cada nodo tiene su propio almacén de imágenes; habría que cargarlas aparte.

Por eso en los manifiestos de backend, frontend y db-init está `imagePullPolicy: IfNotPresent`: le dice a Kubernetes "si la imagen ya está en la máquina, úsala; no la busques en internet".

---

## 4. Los comandos que se ejecutaron

```powershell
cd C:\Personal\Boss\InventarioPro

# 4.1 Apuntar kubectl al cluster de Docker Desktop
kubectl config use-context docker-desktop

# 4.2 Verificar que las imágenes propias existen (construidas antes con docker compose)
docker images | Select-String inventariopro

# 4.3 Crear todo lo que está en la carpeta k8s
kubectl apply -f k8s/

# 4.4 Ver cómo arrancan los pods (Ctrl+C para salir)
kubectl get pods -n inventariopro -w
```

`kubectl apply -f k8s/` lee los archivos en orden alfabético (por eso empiezan con 00, 01, 02...) y respondió:

```
namespace/inventariopro created
secret/inventariopro-secretos created
persistentvolumeclaim/sqlserver-datos created
deployment.apps/sqlserver created
service/sqlserver created
job.batch/db-init created
configmap/floci-init created
deployment.apps/floci created
service/floci created
job.batch/s3-init created
deployment.apps/backend created
service/backend created
deployment.apps/frontend created
service/frontend created
```

---

## 5. Qué hace cada archivo de la carpeta `k8s`

| Archivo | Crea | Para qué |
|---|---|---|
| `00-namespace.yaml` | Namespace `inventariopro` | Separa la app del resto del cluster. |
| `01-secret.yaml` | Secret | Guarda la contraseña de `sa` (solo demo). Backend, SQL Server y db-init la leen de aquí. |
| `02-sqlserver.yaml` | PVC + Deployment + Service (ClusterIP) | SQL Server 2022 con disco persistente. El Service es **ClusterIP**: solo se puede llegar desde dentro del cluster (más seguro). |
| `03-db-init-job.yaml` | Job | Espera a SQL Server y ejecuta los scripts 01 a 04 (base, tablas, procedimientos, datos de ejemplo). Termina en estado **Completed**. |
| `04-floci.yaml` | ConfigMap + Deployment + Service + Job | Floci (S3 simulado, sin cuenta ni token). El Job `s3-init` corre el AWS CLI y crea el bucket de imágenes. |
| `05-backend.yaml` | Deployment (2 réplicas) + Service (NodePort 30500) | La API en C#. Dos copias para alta disponibilidad: si una cae, la otra sigue atendiendo. |
| `06-frontend.yaml` | Deployment (2 réplicas) + Service (NodePort 30080) | Angular servido por nginx; nginx pasa las rutas `/api` al Service `backend`. |

**¿Cómo se encuentran entre sí?** Por el nombre del Service. El backend se conecta a `sqlserver:1433` y a `floci:4566`; el frontend envía `/api` a `backend:8080`. Kubernetes tiene un DNS interno que traduce esos nombres a la IP correcta.

**NodePort vs ClusterIP:** NodePort abre un puerto (30000-32767) en tu PC para entrar desde el navegador. ClusterIP solo existe dentro del cluster.

---

## 6. Resultado final

```
pod/backend-...      1/1 Running     (2 copias)
pod/frontend-...     1/1 Running     (2 copias)
pod/sqlserver-...    1/1 Running
pod/floci-...        1/1 Running
pod/db-init-...      0/1 Completed   (terminó bien: la base está lista)
pod/s3-init-...      0/1 Completed   (terminó bien: el bucket existe)
```

| Qué | Dirección |
|---|---|
| Aplicación | http://localhost:30080 |
| Swagger (API) | http://localhost:30500/swagger |
| Floci (S3) | http://localhost:30566 |
| SQL Server | solo dentro del cluster (ver sección 8) |

Pruebas hechas: la página respondió 200, y `/api/categorias` y `/api/productos` devolvieron datos a través del frontend.

---

## 7. Comandos útiles para practicar (y para mostrar en una entrevista)

```powershell
# Ver todo lo del proyecto
kubectl get all -n inventariopro

# Ver los logs de la API
kubectl logs deploy/backend -n inventariopro

# Escalar el backend a 3 copias
kubectl scale deploy/backend --replicas=3 -n inventariopro

# Prueba de autorrecuperación: borra un pod y mira cómo Kubernetes crea otro solo
kubectl get pods -n inventariopro
kubectl delete pod <nombre-de-un-pod-backend> -n inventariopro
kubectl get pods -n inventariopro

# Ver detalles y eventos de un pod (útil cuando algo falla)
kubectl describe pod <nombre-del-pod> -n inventariopro
```

---

## 8. Conectarse a la base de datos del cluster

```powershell
kubectl port-forward -n inventariopro svc/sqlserver 1434:1433
```
Deja esa ventana abierta y conéctate con SSMS o Azure Data Studio a `localhost,1434`, usuario `sa`, contraseña de demo del archivo `.env`.
(Se usa 1434 para no chocar con el SQL Server de Docker Compose en 1433.)

---

## 9. Apagar o borrar

```powershell
# Borra todo el proyecto del cluster (incluida la base de datos de Kubernetes)
kubectl delete namespace inventariopro

# Volver a instalarlo
kubectl apply -f k8s/
```
Para apagar el cluster completo: Docker Desktop > Kubernetes > **Stop**.

**Docker Compose y Kubernetes son independientes:** cada uno tiene su propia copia de la base de datos. Usa uno a la vez para no gastar memoria (Compose: `docker compose down`).

---

## 10. Cómo contarlo en una entrevista (inglés)

> "I containerized the app with Docker and then deployed it to a local Kubernetes cluster on Docker Desktop. I wrote the manifests myself: a namespace, a Secret for the database password, a PersistentVolumeClaim so SQL Server keeps its data, a Job that runs the database scripts once, and Deployments with two replicas for the API and the frontend. Services connect everything by name through Kubernetes DNS, and NodePort services expose the app on my machine. When the cluster failed to start, I checked the logs, found the kubelet rejected cgroup v1, updated the WSL kernel to get cgroup v2, and it worked."
