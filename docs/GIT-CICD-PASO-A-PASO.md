# InventarioPro — Git, GitHub Actions y el registro de imágenes

<!--
  Proyecto : InventarioPro
  Archivo  : docs/GIT-CICD-PASO-A-PASO.md
  Autor    : Jesus Duarte
  Fecha    : 2026-12-02
-->

Guía para simular el flujo de una empresa, **gratis**.

- **Tu laptop** hace dos papeles: la computadora del programador y el servidor.
- **GitHub** guarda el código.
- **GitHub Actions** construye las imágenes (como lo haría un pipeline de la empresa).
- **GitHub Container Registry (ghcr.io)** guarda esas imágenes (equivalente gratis de **Amazon ECR**).
- **Kubernetes de Docker Desktop** las descarga y las corre (equivalente gratis de **Amazon EKS**).

El repositorio ya existe y está vacío (sin commits):
https://github.com/adminproac/InventarioPro

Es **público**, rama por defecto: **main**.

---

## 1. Conceptos (para entender y para la entrevista)

| Concepto | Qué es, en una frase |
|---|---|
| **Git** | Programa en tu computadora que guarda el historial del código (quién cambió qué y cuándo). |
| **Repositorio** | La carpeta del proyecto con ese historial. En GitHub es la copia remota: `adminproac/InventarioPro`. |
| **Commit** | Una "foto" de tus archivos con un mensaje. Ejemplo: "Cambié el título del menú". |
| **Push** | Enviar tus commits de tu laptop a GitHub. |
| **CI/CD** | *Continuous Integration / Continuous Delivery*. Al hacer push, una máquina construye y publica el producto sola, sin que tú lo hagas a mano. |
| **GitHub Actions** | El CI/CD de GitHub. El archivo `.github/workflows/ci-cd.yml` es la receta. |
| **Registro de contenedores** | Una "bodega" de imágenes Docker. Kubernetes las descarga de ahí. |
| **GHCR** (`ghcr.io`) | GitHub Container Registry. Equivalente **gratis** de **Amazon ECR**. |
| **EKS** | Amazon Elastic Kubernetes Service: un clúster de Kubernetes en AWS (cuesta dinero). Aquí lo simula el Kubernetes de Docker Desktop. |

Flujo de una empresa frente a lo que hacemos aquí:

```mermaid
flowchart LR
    DEV["1. Tu laptop<br/>equipo de desarrollo"] -->|git push| GH["2. GitHub<br/>repositorio"]
    GH -->|dispara| GHA["3. GitHub Actions<br/>CI/CD"]
    GHA -->|docker build y docker push| REG["4. ghcr.io<br/>como Amazon ECR"]
    REG -->|kubectl apply<br/>imagePullPolicy Always| K8S["5. Kubernetes en tu PC<br/>como Amazon EKS"]
    K8S --> APP["6. http://localhost:30080"]
```

En una empresa el paso 5 sería un clúster real en Amazon EKS, en una región de AWS.

---

## 2. Antes de empezar

1. Docker Desktop está abierto y Kubernetes en verde.
2. Tienes Git para Windows: https://git-scm.com/download/win
3. Cierra la aplicación si la estás editando, para no perder cambios al extraer archivos.
4. El zip `InventarioPro-git-cicd.zip` tiene **solo los archivos nuevos o cambiados**. Se extrae **encima** de `C:\Personal\Boss\InventarioPro`.

Si antes cambiaste las réplicas del frontend a 3, después de extraer vuelve a poner `replicas: 3` en `k8s\06-frontend.yaml` y guarda.

---

## 3. Pasos en PowerShell (desde tu laptop)

Abre **PowerShell**.

### Paso 1 — Extrae los archivos nuevos encima del proyecto

Copia `InventarioPro-git-cicd.zip` a `C:\Personal\Boss\InventarioPro`. Luego:

```powershell
cd C:\Personal\Boss\InventarioPro
tar -xf InventarioPro-git-cicd.zip
```

Si te pregunta si reemplazas archivos, di que sí. El archivo `.env` **no** viene en este zip (no se toca).

### Paso 2 — Mira si la carpeta ya es un repositorio de Git

```powershell
cd C:\Personal\Boss\InventarioPro
git status
```

Lee el mensaje:

- Si dice `not a git repository` → sigue el **Paso 3A**.
- Si dice `On branch ...` o lista archivos → sigue el **Paso 3B**.

### Paso 3A — La carpeta todavía no es un repositorio (lo más probable)

Primero revisa que Git sepa tu nombre y correo (hacen falta para el commit):

```powershell
git config user.name
git config user.email
```

Si no sale nada, pon tu nombre de autor y el correo de tu cuenta de GitHub
(lo ves en https://github.com/settings/emails):

```powershell
git config user.name "Jesus Duarte"
git config user.email "TU-CORREO-DE-GITHUB"
```

Ahora crea el repositorio local, haz el primer commit y súbelo.
El repositorio de GitHub está **vacío**, así que este push es el primero y no hay que fusionar historiales:

```powershell
cd C:\Personal\Boss\InventarioPro
git init
git branch -M main
git add .
git status
```

En `git status` **no** debe aparecer `.env`. Sí deben aparecer `.env.example`, `.github\workflows\ci-cd.yml`, `docs\GIT-CICD-PASO-A-PASO.md` y los YAML de `k8s\`.

```powershell
git commit -m "Primer commit: InventarioPro con Docker, Kubernetes y pipeline CI/CD"
git remote add origin https://github.com/adminproac/InventarioPro.git
git push -u origin main
```

Al hacer `git push` se abre el navegador (**Git Credential Manager**). Entra con tu cuenta de GitHub `@adminproac` y autoriza. No pegues ninguna contraseña en el chat ni en PowerShell.

### Paso 3B — La carpeta ya es un repositorio de Git

```powershell
cd C:\Personal\Boss\InventarioPro
git branch -M main
git remote -v
```

- Si `git remote -v` no muestra nada, conecta el remoto:

```powershell
git remote add origin https://github.com/adminproac/InventarioPro.git
```

- Si muestra otra URL, cámbiala a la correcta:

```powershell
git remote set-url origin https://github.com/adminproac/InventarioPro.git
```

Luego:

```powershell
git add .
git status
```

Confirma que `.env` **no** aparece. Si `.env` aparece en verde (ya se había subido antes), sácalo del seguimiento sin borrarlo de tu disco:

```powershell
git rm --cached .env
git status
```

```powershell
git commit -m "Agrega pipeline CI/CD y manifiestos que usan imagenes de GHCR"
git push -u origin main
```

Si el push pide usuario, entra en el navegador con `@adminproac`.

### Paso 4 — Mira el pipeline en GitHub Actions

Abre exactamente esta dirección:

https://github.com/adminproac/InventarioPro/actions

Verás un flujo llamado **CI/CD**. El puntito amarillo significa "está corriendo". El chulito verde significa "terminó bien". La primera vez tarda varios minutos (descarga .NET, Node y SQL Server para construir).

Espera el chulito verde **antes** de seguir. Si queda en rojo, abre esa ejecución, lee el paso que falló y mira la sección 5 (problemas frecuentes).

### Paso 5 — Haz públicas las 3 imágenes (solo la primera vez)

Aunque el repositorio es público, **GitHub crea cada paquete de ghcr.io como privado**.
Kubernetes no puede descargarlos hasta que los pases a públicos. Es un cambio **por una sola vez** en cada imagen (después, cada push nuevo sigue público).

Cuando el pipeline ya terminó en verde, abre **estas 3 direcciones**, una por una:

1. https://github.com/users/adminproac/packages/container/inventariopro-database/settings
2. https://github.com/users/adminproac/packages/container/inventariopro-backend/settings
3. https://github.com/users/adminproac/packages/container/inventariopro-frontend/settings

En cada página, baja hasta **Danger Zone** → **Change visibility** → **Public**.
GitHub te pide que escribas el nombre del paquete para confirmar (por ejemplo `inventariopro-backend`).

Aviso de GitHub: una vez que el paquete es público, no se puede volver a privado. Para este proyecto de portafolio eso es lo que queremos (los reclutadores también pueden ver las imágenes).

También puedes ver la lista aquí: https://github.com/adminproac?tab=packages

### Paso 6 — Despliega en Kubernetes (tu PC hace de servidor)

```powershell
cd C:\Personal\Boss\InventarioPro
kubectl config use-context docker-desktop
kubectl apply -f k8s\
kubectl rollout restart deployment/frontend -n inventariopro
kubectl rollout restart deployment/backend -n inventariopro
kubectl get pods -n inventariopro
```

Si `kubectl apply` se queja del Job `db-init` (campo inmutable), **ignóralo**: la base de datos ya se creó la vez anterior. No borres el Job si SQL Server ya tiene las tablas.

Espera a que frontend y backend queden `Running`.

### Paso 7 — Comprueba que las imágenes vienen de ghcr.io

```powershell
kubectl describe pod -n inventariopro -l app=frontend
```

En la salida busca una línea como:

```text
Image:          ghcr.io/adminproac/inventariopro-frontend:latest
```

Si todavía dice `inventariopro-frontend:1.0`, el manifiesto no se actualizó. Revisa que extraíste el zip en la carpeta correcta y vuelve a correr `kubectl apply -f k8s\`.

### Paso 8 — Abre la aplicación

http://localhost:30080

Swagger de la API: http://localhost:30500/swagger

---

## 4. Ciclo completo (el demo que más impresiona en una entrevista)

Esto demuestra el camino entero: cambias código en tu equipo → Git → Actions construye → Kubernetes descarga la imagen nueva.

1. En Visual Studio Code abre `frontend\src\app\paginas\dashboard\dashboard.html` y cambia el título, por ejemplo de `Dashboard` a `Dashboard (CI/CD)`:

```html
<h2 class="mb-4">Dashboard (CI/CD)</h2>
```

2. Guarda el archivo y en PowerShell:

```powershell
cd C:\Personal\Boss\InventarioPro
git add frontend/src/app/paginas/dashboard/dashboard.html
git commit -m "Cambia el titulo del Dashboard para probar el pipeline"
git push
```

3. Espera el chulito verde en https://github.com/adminproac/InventarioPro/actions

4. Pide a Kubernetes que baje la imagen nueva (hace falta porque la etiqueta sigue siendo `latest`):

```powershell
kubectl rollout restart deployment/frontend -n inventariopro
kubectl rollout status deployment/frontend -n inventariopro
```

5. Recarga http://localhost:30080 (a veces con Ctrl+F5). Debes ver el nuevo título.

Si no cambia, espera unos segundos a que el Pod quede `Running` y recarga de nuevo.

---

## 5. Problemas frecuentes

### `git push` rechazado (*rejected* o *failed to push*)

- ¿Entraste en el navegador con la cuenta **adminproac**?
- El repositorio remoto está vacío, no deberías necesitar `git pull` la primera vez.
- Si más adelante el remoto ya tiene commits que tú no tienes:

```powershell
git pull origin main --rebase
git push
```

### Actions falla al subir la imagen (*denied*, *unauthorized* o *permission denied* en ghcr.io)

Abre exactamente: https://github.com/adminproac/InventarioPro/settings/actions

En **Workflow permissions** elige **Read and write permissions**, guarda, y vuelve a lanzar el flujo en https://github.com/adminproac/InventarioPro/actions (botón **Re-run all jobs**).

### Los Pods quedan en `ImagePullBackOff` o `ErrImagePull`

Casi siempre las imágenes siguen **privadas**. Repite el Paso 5 (las 3 URLs) y luego:

```powershell
kubectl rollout restart deployment/frontend -n inventariopro
kubectl rollout restart deployment/backend -n inventariopro
kubectl get pods -n inventariopro
```

Para leer el error exacto:

```powershell
kubectl describe pod -n inventariopro -l app=frontend
```

Al final, en *Events*, debe desaparecer el error de pull cuando el paquete ya es público.

### El Job `db-init` no deja hacer `kubectl apply`

Es normal si el Job ya corrió antes. Déjalo. Solo vuelve a crearlo si estás armando el clúster desde cero (namespace nuevo):

```powershell
kubectl delete job db-init -n inventariopro
kubectl apply -f k8s\03-db-init-job.yaml
```

No lo hagas si la base ya tiene datos, a menos que quieras correr los scripts otra vez.

### `git status` sigue mostrando `.env`

El `.gitignore` nuevo debe ocultarlo. Si aún aparece, no hagas commit de ese archivo. Si ya estaba tracked:

```powershell
git rm --cached .env
```

### El primer `git commit` dice *Please tell me who you are*

Hiciste falta el Paso 3A de `git config user.name` y `git config user.email`.

---

## 6. Frases en inglés para la entrevista

*"I set up a CI/CD pipeline with GitHub Actions. On every push to main, the workflow builds three Docker images and pushes them to GitHub Container Registry, which plays the same role as Amazon ECR."*

*"My laptop is the development machine: I commit and push with Git. Kubernetes on Docker Desktop stands in for Amazon EKS and pulls the images from the registry."*

*"In production I would use Amazon ECR and Amazon EKS. Locally I used the free equivalents: GHCR and Docker Desktop Kubernetes, with the same manifests."*

*"The Kubernetes manifests use imagePullPolicy Always so the cluster pulls the latest image from the registry instead of a local build."*

*"The .env file with the database password is in .gitignore. Only .env.example is in the repository. In production the secret would come from AWS Secrets Manager, not from a file in Git."*
