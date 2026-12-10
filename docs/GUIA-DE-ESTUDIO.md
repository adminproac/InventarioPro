<!--
  Proyecto : InventarioPro
  Archivo  : docs/GUIA-DE-ESTUDIO.md
  Autor    : Jesus Duarte
  Fecha    : 2026-12-01
-->
# Guía de estudio de InventarioPro

Esta guía explica el proyecto **capa por capa**, en el orden en que viaja una
petición. Léela con el código abierto al lado. Al final hay **preguntas de
entrevista** (español e inglés) y un **pitch de 2 minutos**.

## Índice

1. [Qué problema resuelve](#1-qué-problema-resuelve)
2. [El recorrido de una petición](#2-el-recorrido-de-una-petición-de-angular-al-procedimiento-y-de-vuelta)
3. [Base de datos: tablas, PK y FK](#3-base-de-datos-tablas-pk-y-fk)
4. [Procedimientos almacenados](#4-procedimientos-almacenados)
5. [Backend en C#](#5-backend-en-c)
6. [Frontend en Angular](#6-frontend-en-angular)
7. [Imágenes en S3 con Floci](#7-imágenes-en-s3-con-floci)
8. [Docker y Docker Compose](#8-docker-y-docker-compose)
9. [Kubernetes](#9-kubernetes)
10. [Docker vs Kubernetes](#10-docker-vs-kubernetes)
11. [Por qué elegí cada tecnología](#11-por-qué-elegí-cada-tecnología)
12. [Cómo lo mejoraría](#12-cómo-lo-mejoraría-siguiente-versión)
13. [Preguntas de entrevista](#13-preguntas-de-entrevista-español--english)
14. [Pitch de 2 minutos](#14-pitch-de-2-minutos)
15. [Ejercicios para practicar](#15-ejercicios-para-practicar)

---

## 1. Qué problema resuelve

Una pequeña tienda necesita saber **qué productos tiene, cuántas unidades
quedan, quién se los vende y qué compran sus clientes**. InventarioPro permite:

- Crear, ver, editar y borrar (CRUD) categorías, proveedores, productos y clientes.
- Subir una **foto** por producto (se guarda en S3).
- Crear **órdenes** con varias líneas. Al vender, el **stock baja solo** y el
  **total se calcula solo**. Si no hay stock, la orden **no se crea**.
- Ver un **dashboard** con totales, ventas y productos con poco stock.

---

## 2. El recorrido de una petición (de Angular al procedimiento y de vuelta)

Ejemplo: el usuario abre la página **Productos**.

```mermaid
sequenceDiagram
    participant U as Usuario
    participant C as Componente Productos (productos.ts)
    participant S as ProductoService
    participant N as nginx
    participant API as ProductosController (C#)
    participant D as Dapper
    participant SQL as SQL Server

    U->>C: abre /productos
    C->>S: ngOnInit() -> listar()
    S->>N: GET /api/productos
    N->>API: proxy a http://backend:8080/api/productos
    API->>D: QueryAsync<Producto>("usp_Producto_Listar")
    D->>SQL: EXEC dbo.usp_Producto_Listar
    SQL-->>D: filas (con JOIN a Categoria y Proveedor)
    D-->>API: List<Producto>
    API-->>N: 200 OK + JSON
    N-->>S: JSON
    S-->>C: Observable emite la lista
    C->>C: this.lista.set(datos) -> Angular redibuja la tabla
```

Paso a paso:

1. **Componente** (`frontend/src/app/paginas/productos/productos.ts`): en
   `ngOnInit()` llama `this.cargar()`, que llama al servicio.
2. **Servicio** (`servicios/producto.service.ts`): `this.http.get<Producto[]>('/api/productos')`.
   Devuelve un **Observable**; la petición sale cuando el componente hace `.subscribe()`.
3. **nginx** (`frontend/nginx.conf`): todo lo que empieza con `/api/` lo envía al
   contenedor `backend`. El navegador cree que habla con un solo servidor → **sin problemas de CORS**.
4. **Controlador** (`backend/Controllers/ProductosController.cs`): el atributo
   `[HttpGet]` recibe la petición. Abre una conexión con `ConexionDb.Crear()`.
5. **Dapper**: `QueryAsync<Producto>("dbo.usp_Producto_Listar", commandType: StoredProcedure)`
   ejecuta el procedimiento y **convierte cada fila en un objeto `Producto`**
   (empareja columnas con propiedades por nombre).
6. **SQL Server**: el procedimiento hace `SELECT ... INNER JOIN` y devuelve filas.
7. **Respuesta**: `return Ok(productos)` → ASP.NET Core lo convierte a **JSON**
   en *camelCase* (`ProductoId` → `productoId`).
8. **Angular**: `next: (datos) => this.lista.set(datos)`. Como `lista` es una
   **signal**, Angular sabe que cambió y **redibuja** la tabla (`@for (p of lista(); ...)`).

Para **guardar** es igual, pero con `POST`/`PUT` y un cuerpo JSON. Si el
procedimiento lanza un error de negocio (ej. *"Stock insuficiente"*), la API
responde **400** con `{ "mensaje": "..." }` y Angular lo muestra en una alerta roja.

---

## 3. Base de datos: tablas, PK y FK

Archivo: `database/02-crear-tablas.sql`

```mermaid
erDiagram
    Categoria ||--o{ Producto : "tiene"
    Proveedor ||--o{ Producto : "surte"
    Cliente   ||--o{ Orden : "hace"
    Orden     ||--|{ OrdenDetalle : "contiene"
    Producto  ||--o{ OrdenDetalle : "se vende en"

    Categoria {
        int CategoriaId PK
        nvarchar Nombre UK
        nvarchar Descripcion
    }
    Proveedor {
        int ProveedorId PK
        nvarchar Nombre
        nvarchar Telefono
        nvarchar Email
        nvarchar Direccion
    }
    Producto {
        int ProductoId PK
        nvarchar Nombre
        decimal Precio
        int Stock
        nvarchar ImagenUrl
        int CategoriaId FK
        int ProveedorId FK
    }
    Cliente {
        int ClienteId PK
        nvarchar Nombres
        nvarchar Apellidos
        nvarchar Email UK
    }
    Orden {
        int OrdenId PK
        int ClienteId FK
        datetime2 Fecha
        nvarchar Estado
        decimal Total
    }
    OrdenDetalle {
        int OrdenDetalleId PK
        int OrdenId FK
        int ProductoId FK
        int Cantidad
        decimal PrecioUnitario
        decimal Subtotal
    }
```

Conceptos clave:

- **Llave primaria (PK)**: identifica cada fila de forma única. Usé
  `INT IDENTITY(1,1)`: SQL Server genera 1, 2, 3... (llave *subrogada*, sin
  significado de negocio, pequeña y rápida para los JOIN).
- **Llave foránea (FK)**: obliga a que el valor exista en la tabla "padre".
  Ej. `FK_Producto_Categoria`: no puedo crear un producto con `CategoriaId = 99`
  si esa categoría no existe (SQL Server responde el error 547).
- **Relación muchos-a-muchos**: una orden tiene muchos productos y un producto
  está en muchas órdenes. Se resuelve con la tabla intermedia **OrdenDetalle**.
- **Restricciones**:
  - `CHECK (Precio >= 0)`, `CHECK (Stock >= 0)`, `CHECK (Cantidad > 0)`.
  - `CHECK (Estado IN ('Pendiente','Pagada','Cancelada'))`.
  - `UNIQUE (Nombre)` en Categoria y `UNIQUE (Email)` en Cliente.
  - `DEFAULT (SYSDATETIME())` para la fecha de la orden.
- **ON DELETE CASCADE** en `FK_OrdenDetalle_Orden`: si borro una orden, SQL
  Server borra sus líneas. En las otras FK **no** uso cascada: no quiero que
  borrar una categoría borre productos por accidente.
- **Columna calculada** `Subtotal AS (Cantidad * PrecioUnitario) PERSISTED`:
  nunca queda desactualizada. Por eso los scripts usan `SET QUOTED_IDENTIFIER ON`.
- **PrecioUnitario copiado**: guardo el precio **del momento de la venta**. Si
  el precio del producto cambia mañana, las órdenes viejas no cambian.
- **Normalización (3FN)**: el nombre de la categoría vive solo en `Categoria`;
  `Producto` guarda solo el `CategoriaId`. Para mostrar el nombre se hace JOIN.
- **Scripts re-ejecutables**: `IF DB_ID(...) IS NULL`, `IF OBJECT_ID(...) IS NULL`,
  `CREATE OR ALTER` y "solo inserta datos si la tabla está vacía". Así Docker
  puede correrlos cada vez que arranca sin perder datos.

---

## 4. Procedimientos almacenados

Archivo: `database/03-procedimientos.sql` (32 procedimientos).

Nombres: `usp_<Tabla>_<Acción>` → `Listar`, `ObtenerPorId`, `Insertar`,
`Actualizar`, `Eliminar` (+ `usp_Producto_ActualizarImagen` y `usp_Dashboard_Resumen`).

**Por qué procedimientos almacenados:**

1. **Seguridad**: los parámetros (`@Nombre`) evitan **SQL Injection**; además
   se puede dar permiso solo de `EXECUTE` al usuario de la API.
2. **Reglas en un solo lugar**: el stock y el total se calculan en SQL, no
   importa quién llame (la API, un reporte, otro sistema).
3. **Rendimiento**: SQL Server guarda el plan de ejecución y lo reutiliza.

**Patrones que uso:**

- `SET NOCOUNT ON` → no envía mensajes "(1 row affected)".
- `SELECT CAST(SCOPE_IDENTITY() AS INT)` → devuelve el Id recién creado
  (la API lo lee con `ExecuteScalarAsync<int>`).
- `SELECT @@ROWCOUNT AS FilasAfectadas` → si es 0, la API responde **404**.
- `THROW 50001, N'mensaje', 1` → errores de negocio. La API atrapa
  `SqlException` con número ≥ 50000 y responde **400** con el mensaje.
- **Validar antes de borrar**: `usp_Categoria_Eliminar` revisa si hay
  productos y lanza un mensaje claro en vez del error técnico de la FK.

**La lógica más interesante: `usp_OrdenDetalle_Insertar`**

```sql
SET XACT_ABORT ON;                         -- si algo falla, deshace todo
SELECT @Precio = Precio, @Stock = Stock    -- 1. leer precio y stock
FROM dbo.Producto WHERE ProductoId = @ProductoId;
IF @Stock < @Cantidad THROW 50007, N'Stock insuficiente...', 1;   -- 2. validar
BEGIN TRANSACTION;
    INSERT INTO dbo.OrdenDetalle (...) VALUES (...);              -- 3. línea
    UPDATE dbo.Producto SET Stock = Stock - @Cantidad ...;        -- 4. stock
    UPDATE dbo.Orden SET Total = (SELECT SUM(Subtotal) ...);      -- 5. total
COMMIT TRANSACTION;
```

**Transacción** = "todo o nada" (propiedades **ACID**: Atomicidad,
Consistencia, Aislamiento, Durabilidad). Si el paso 4 fallara, el paso 3 se
deshace.

`usp_OrdenDetalle_Actualizar` ajusta el stock por la **diferencia** (de 2 a 5
unidades → descuenta 3 más). `usp_Orden_Eliminar` **devuelve el stock** de
todas las líneas antes de borrar la orden.

---

## 5. Backend en C#

Carpeta: `backend/`

| Archivo | Qué hace |
|---|---|
| `Program.cs` | Configura todo: controladores, Swagger, CORS, `ConexionDb`, cliente S3, manejo de errores SQL. |
| `Datos/ConexionDb.cs` | Lee la cadena de conexión y crea `SqlConnection`. |
| `Models/*.cs` | Clases que representan filas (Categoria, Producto, Orden...). Tienen validaciones `[Required]`, `[Range]`. |
| `Controllers/*.cs` | Un controlador por entidad; cada método llama a un procedimiento. |
| `appsettings.json` | Valores por defecto (para `dotnet run` local). |
| `Dockerfile` | Imagen *multi-stage* (SDK para compilar, runtime para ejecutar). |

Conceptos:

- **REST**: recursos con URL (`/api/productos`) y verbos HTTP: `GET` (leer),
  `POST` (crear), `PUT` (actualizar), `DELETE` (borrar).
- **Códigos HTTP**: `200 OK`, `204 No Content` (actualizado/borrado),
  `400 Bad Request` (validación o regla de negocio), `404 Not Found`, `500` (error inesperado).
- **`[ApiController]`**: si el modelo no es válido (ej. nombre vacío), responde
  400 automáticamente, sin escribir `if`.
- **Inyección de dependencias (DI)**: en `Program.cs` registro
  `AddSingleton<ConexionDb>()` y `AddSingleton<IAmazonS3>(...)`. ASP.NET Core
  las entrega en el constructor del controlador. Ventaja: el controlador no
  crea sus dependencias → más fácil de probar y de cambiar.
- **async/await**: `await conexion.QueryAsync(...)` libera el hilo mientras
  SQL Server responde → la API atiende más peticiones a la vez.
- **`using var conexion`**: cierra la conexión al terminar el método.
  SqlClient usa *connection pooling*, así que abrir/cerrar es barato.
- **Dapper vs Entity Framework**: Dapper es un *micro-ORM*: yo escribo (o llamo)
  el SQL y Dapper solo mapea filas a objetos. Es muy rápido y encaja perfecto
  con procedimientos almacenados. EF Core genera el SQL por mí (más
  productivo para CRUD simple, menos control).
- **Parámetros anónimos**: `new { CategoriaId = id, categoria.Nombre }` →
  Dapper los convierte en `@CategoriaId`, `@Nombre`. Paso solo los que el
  procedimiento espera.
- **Transacción en C#** (`OrdenesController.Crear`): abro la conexión,
  `BeginTransaction()`, inserto el encabezado y cada línea **con la misma
  transacción**, y `Commit()` al final. Si una línea falla, la excepción sale
  del método y `using` deshace todo → **nunca queda una orden a medias**.
- **Middleware de errores** (`app.Use(...)` en `Program.cs`): un solo lugar
  convierte `SqlException` 50000+, 547 (FK/CHECK) y 2627 (UNIQUE) en
  respuestas 400 con `{ mensaje }`.
- **Configuración por variables de entorno**: `ConnectionStrings__InventarioDb`
  reemplaza `ConnectionStrings:InventarioDb` de `appsettings.json`. El doble
  guion bajo `__` significa "sección". Así el mismo código corre en mi PC,
  en Docker y en Kubernetes.
- **Swagger** (`/swagger`): documentación interactiva generada desde los
  controladores. Sirve para probar la API sin el frontend.
- **CORS**: el navegador bloquea llamadas a otro "origen" (otro puerto). Lo
  permito para `localhost:4200` (modo desarrollo). En Docker no hace falta
  porque nginx sirve frontend y API bajo el mismo origen.
- **Endpoint de salud** `/api/salud`: Kubernetes lo usa en las *probes*.

---

## 6. Frontend en Angular

Carpeta: `frontend/src/app/`

| Archivo | Qué hace |
|---|---|
| `app.ts` / `app.html` | Componente raíz: barra de navegación + `<router-outlet>`. |
| `app.routes.ts` | Rutas: `/`, `/categorias`, `/proveedores`, `/productos`, `/clientes`, `/ordenes`. |
| `app.config.ts` | Providers globales: `provideRouter`, `provideHttpClient`. |
| `modelos.ts` | Interfaces TypeScript (el "contrato" con la API) + `mensajeDeError()`. |
| `servicios/*.service.ts` | Un servicio por entidad, usa `HttpClient`. |
| `paginas/*/` | Una página por entidad: `.ts` (lógica) + `.html` (vista). |

Conceptos:

- **SPA (Single Page Application)**: hay un solo `index.html`; Angular cambia
  el contenido sin recargar la página.
- **Componentes standalone**: cada componente declara lo que usa en
  `imports: [FormsModule, CurrencyPipe]`. Ya no se necesitan `NgModule`.
- **Servicios + `inject()`**: `private productoService = inject(ProductoService)`.
  `@Injectable({ providedIn: 'root' })` = una sola instancia para toda la app.
  Los componentes **no** usan `HttpClient` directo: separación de responsabilidades.
- **Observables (RxJS)**: `http.get()` devuelve un Observable; la petición
  sale con `.subscribe({ next, error })`.
- **Signals**: `lista = signal<Producto[]>([])`, se lee con `lista()` y se
  cambia con `lista.set(...)`. Angular redibuja solo lo que depende de esa
  signal. `computed()` (en Órdenes, `totalCarrito`) se recalcula solo.
  Este proyecto usa Angular **sin zone.js** (*zoneless*): las signals avisan los cambios.
- **Formularios por plantilla**: `[(ngModel)]="formulario.nombre"` une el input
  con la propiedad en **dos vías**. `#f="ngForm"` y `[disabled]="f.invalid"`
  desactivan "Guardar" si falta un campo `required`.
- **Control de flujo nuevo**: `@if`, `@for (... ; track id)`, `@empty`.
- **Pipes**: `currency:'USD'` y `date:'short'` dan formato en la vista.
- **Un mismo formulario para crear y editar**: si el Id es 0 → `insertar`;
  si no → `actualizar`. "Editar" copia la fila con `{ ...producto }` para no
  modificar la tabla antes de guardar.
- **Subir archivo**: `FormData` + `append('archivo', archivo)` → el nombre
  debe ser igual al parámetro `IFormFile archivo` del controlador.
- **Carrito en Órdenes**: las líneas viven en el navegador hasta que pulso
  "Crear orden"; entonces envío **una sola** petición. El total del carrito es
  solo una vista previa: **el precio real lo pone SQL Server**.
- **Proxy**: en desarrollo (`npm start`) `proxy.conf.json` envía `/api` a
  `localhost:5000`; en Docker lo hace nginx. Por eso los servicios usan URLs
  relativas (`/api/productos`) y no hay que cambiar código entre ambientes.
- **Bootstrap 5**: `container`, `row`/`col-*` (grid), `card`, `table`,
  `btn`, `alert`, `form-control`, `navbar`. Se carga en `angular.json`.

---

## 7. Imágenes en S3 con Floci

- **S3** guarda archivos (objetos) en **buckets**. La base de datos guarda solo
  la **URL** de la imagen → la base no crece con archivos pesados.
- **Floci** simula AWS en un contenedor (licencia MIT, imagen
  `floci/floci:latest`). Reemplazó a LocalStack: desde marzo de 2026 la imagen
  comunitaria de LocalStack pide cuenta y `LOCALSTACK_AUTH_TOKEN`. Floci
  escucha en el mismo puerto **4566**, acepta `test` / `test` y no pide token.
- El código usa el **SDK oficial** `AWSSDK.S3`. Para Floci configuro
  `ServiceURL = http://floci:4566` y `ForcePathStyle = true`
  (URL tipo `http://host/bucket/archivo`). En AWS real dejo `ServiceUrl`
  vacío y uso la región → **el mismo código**.
- Hay dos URLs: `S3__ServiceUrl` (la API llega a Floci por la red interna
  de Docker) y `S3__PublicUrl` (el navegador ve la imagen en `localhost:4566`).
- El bucket lo crea `aws/init-s3.sh` en el contenedor de un solo uso `s3-init`
  (`amazon/aws-cli` con `--endpoint-url`). El hook `awslocal` de LocalStack no
  existe en la imagen `latest` de Floci. Por si acaso, la API también crea el
  bucket si no existe.
- Detalles del despliegue real (ECR, EKS/ECS, RDS, IAM) en `aws/README.md`.

---

## 8. Docker y Docker Compose

- **Imagen**: plantilla de solo lectura con el programa y todo lo que necesita.
- **Contenedor**: una imagen **en ejecución** (proceso aislado).
- **Dockerfile multi-stage** (backend y frontend): una etapa pesada compila
  (SDK de .NET / Node) y la etapa final solo copia el resultado (runtime de
  ASP.NET / nginx) → imagen final más pequeña y segura.
- **Cache de capas**: copio primero `*.csproj` / `package.json` y restauro
  paquetes; si solo cambia el código, Docker no vuelve a descargar paquetes.
- **docker-compose.yml**: define 6 servicios, la red y el volumen:
  - `sqlserver` con **healthcheck** (`SELECT 1`) y volumen `sqldata` (datos persistentes).
  - `db-init` espera `service_healthy`, corre los scripts y termina.
  - `floci` publica el puerto 4566 y usa el healthcheck de la imagen.
  - `s3-init` espera a que Floci esté healthy, crea el bucket y termina.
  - `backend` espera `service_completed_successfully` de `db-init` y de `s3-init`.
  - `frontend` (nginx) depende del backend.
  - Los contenedores se llaman por **nombre de servicio** (DNS interno):
    el backend usa `Server=sqlserver,1433`, no `localhost`.
- **Variables**: la contraseña está en `.env` (`${MSSQL_SA_PASSWORD}`).
- **Comandos útiles**: `docker compose up --build`, `docker compose ps`,
  `docker compose logs backend`, `docker compose down`, `docker compose down -v`.

---

## 9. Kubernetes

Carpeta: `k8s/` (archivos numerados para aplicarlos en orden).

| Objeto | Archivo | Para qué |
|---|---|---|
| Namespace | `00-namespace.yaml` | "Carpeta" `inventariopro`; se borra todo de una vez. |
| Secret | `01-secret.yaml` | Contraseña y cadena de conexión (demo). |
| PVC | `02-sqlserver.yaml` | 2 GB de disco que sobreviven reinicios del Pod. |
| Deployment | `02`, `04`, `05`, `06` | Crea y vigila Pods; si uno muere, crea otro. |
| Service | `02`, `04`, `05`, `06` | Nombre DNS fijo + balanceo entre Pods. |
| Job | `03-db-init-job.yaml`, `04-floci.yaml` | Corre los scripts SQL una vez; `s3-init` crea el bucket. |
| ConfigMap | `04-floci.yaml` | Script `init-s3.sh` que crea el bucket en Floci. |

Conceptos:

- **Pod**: la unidad mínima (uno o más contenedores).
- **Deployment con `replicas: 2`** (backend y frontend): dos copias; el
  Service reparte el tráfico. Si borro un Pod, Kubernetes crea otro
  (*self-healing*). Escalar: `kubectl scale deploy/backend --replicas=3 -n inventariopro`.
- **SQL Server con 1 réplica**: una base de datos no se escala solo
  multiplicando Pods (necesitaría replicación); por eso usa PVC y 1 copia.
- **Service ClusterIP** (sqlserver): solo dentro del cluster.
  **NodePort** (30080, 30500, 30566): accesible desde mi PC.
- **Probes**: `readinessProbe` (¿listo para recibir tráfico?) y
  `livenessProbe` (¿sigue vivo? si no, reiniciar) llaman a `/api/salud`.
- **requests/limits**: cuánta CPU/RAM reservar y el máximo permitido.
- **`imagePullPolicy: IfNotPresent`**: usa las imágenes que construí con
  `docker compose build` (Docker Desktop las comparte con Kubernetes).
- **Comandos**: `kubectl apply -f k8s/`, `kubectl get pods -n inventariopro`,
  `kubectl logs`, `kubectl describe pod`, `kubectl port-forward`,
  `kubectl delete namespace inventariopro`.

---

## 10. Docker vs Kubernetes

| | Docker Compose | Kubernetes |
|---|---|---|
| Qué es | Herramienta para correr varios contenedores en **una máquina**. | Orquestador para correr contenedores en un **cluster** de máquinas. |
| Escalar | Manual. | `replicas`, autoescalado (HPA). |
| Si un contenedor muere | Puede reiniciarse (`restart`), pero sin balanceo. | Self-healing: crea otro Pod y el Service lo usa. |
| Red | Nombre del servicio. | Service + DNS del cluster. |
| Ideal para | Desarrollo local, demos, proyectos pequeños. | Producción, alta disponibilidad, muchos servicios. |

Frase para la entrevista: *"Docker empaqueta la aplicación; Kubernetes
decide dónde y cuántas copias corren, y las mantiene vivas."*

---

## 11. Por qué elegí cada tecnología

- **Angular**: framework completo (rutas, HTTP, formularios) con TypeScript;
  muy usado en empresas.
- **Bootstrap**: diseño *responsive* rápido sin escribir mucho CSS.
- **ASP.NET Core / .NET 10 LTS**: rápido, multiplataforma, soporte largo (LTS).
- **Dapper + procedimientos**: control total del SQL y rendimiento.
- **SQL Server Express**: gratis, relacional, el estándar en empresas .NET.
- **Docker**: "funciona en mi máquina" = funciona en todas.
- **Kubernetes**: el estándar para producción; Docker Desktop lo trae gratis.
- **Floci**: practicar AWS sin tarjeta de crédito, sin cuenta y sin token. Reemplaza a LocalStack.

---

## 12. Cómo lo mejoraría (siguiente versión)

- **Autenticación** con JWT (login, roles Administrador/Vendedor).
- **Pruebas**: xUnit para la API, pruebas de componentes en Angular, pruebas
  de los procedimientos con tSQLt.
- **Paginación y búsqueda** en las listas (`OFFSET ... FETCH` en SQL).
- **CI/CD** con GitHub Actions (build, tests, imágenes a ECR, deploy a EKS).
- **Logs y monitoreo** (Serilog, CloudWatch, Prometheus/Grafana).
- **Ingress** en Kubernetes y HTTPS.
- Guardar la contraseña en **AWS Secrets Manager**; usar un usuario de SQL con
  solo permiso `EXECUTE` en vez de `sa`.

---

## 13. Preguntas de entrevista (español / English)

**1. ¿De qué trata tu proyecto? / What is your project about?**
- ES: Es un sistema de inventario y órdenes full stack: Angular y Bootstrap en el frontend, una API en C# con ASP.NET Core, SQL Server con procedimientos almacenados, imágenes en S3, y todo corre en Docker y Kubernetes.
- EN: It's a full-stack inventory and order system: Angular and Bootstrap on the front end, a C# ASP.NET Core API, SQL Server with stored procedures, images on S3, and everything runs on Docker and Kubernetes.

**2. ¿Cómo viaja una petición desde Angular hasta la base de datos? / How does a request travel from Angular to the database?**
- ES: El componente llama a un servicio, el servicio usa HttpClient, nginx envía /api al backend, el controlador usa Dapper para ejecutar un procedimiento almacenado, y el resultado vuelve como JSON.
- EN: The component calls a service, the service uses HttpClient, nginx proxies /api to the backend, the controller uses Dapper to run a stored procedure, and the result comes back as JSON.

**3. ¿Qué es una llave primaria y una foránea? / What are primary and foreign keys?**
- ES: La primaria identifica cada fila de forma única; la foránea apunta a la primaria de otra tabla y garantiza que la relación sea válida.
- EN: A primary key uniquely identifies each row; a foreign key points to another table's primary key and guarantees the relationship is valid.

**4. ¿Por qué usaste procedimientos almacenados? / Why did you use stored procedures?**
- ES: Por seguridad (parámetros contra SQL injection), para tener las reglas del negocio en un solo lugar y por rendimiento, porque SQL Server reutiliza el plan de ejecución.
- EN: For security (parameters prevent SQL injection), to keep business rules in one place, and for performance because SQL Server reuses the execution plan.

**5. ¿Qué es una transacción y dónde la usaste? / What is a transaction and where did you use it?**
- ES: Es un grupo de operaciones que se hacen todas o ninguna. La uso al crear una orden: si una línea no tiene stock, se deshace todo.
- EN: It's a group of operations that either all succeed or none do. I use it when creating an order: if one line has no stock, everything is rolled back.

**6. ¿Qué es ACID? / What is ACID?**
- ES: Atomicidad, Consistencia, Aislamiento y Durabilidad: las garantías de una transacción en una base de datos relacional.
- EN: Atomicity, Consistency, Isolation, and Durability: the guarantees a relational database gives for a transaction.

**7. ¿Cómo controlas el stock? / How do you handle stock?**
- ES: En el procedimiento usp_OrdenDetalle_Insertar: valido que haya stock, inserto la línea, resto las unidades y recalculo el total, todo en una transacción. Al borrar una línea o una orden, el stock se devuelve.
- EN: In the usp_OrdenDetalle_Insertar procedure: I check stock, insert the line, subtract the units, and recalculate the total, all in one transaction. Deleting a line or an order puts the stock back.

**8. ¿Por qué guardas PrecioUnitario en OrdenDetalle? / Why do you store UnitPrice in the order line?**
- ES: Para conservar el precio del momento de la venta; si el precio del producto cambia, las órdenes antiguas no cambian.
- EN: To keep the price at the time of sale; if the product price changes later, old orders stay correct.

**9. ¿Qué es Dapper y por qué no Entity Framework? / What is Dapper and why not Entity Framework?**
- ES: Dapper es un micro-ORM que mapea resultados SQL a objetos. Lo elegí porque trabajo con procedimientos almacenados y quería control y velocidad. EF Core es mejor cuando quieres que el ORM genere el SQL y manejar migraciones.
- EN: Dapper is a micro-ORM that maps SQL results to objects. I chose it because I work with stored procedures and wanted control and speed. EF Core is better when you want the ORM to generate SQL and handle migrations.

**10. ¿Qué es la inyección de dependencias? / What is dependency injection?**
- ES: El framework crea los objetos que una clase necesita y se los entrega por el constructor. En Program.cs registro ConexionDb y el cliente de S3, y los controladores los reciben.
- EN: The framework creates the objects a class needs and passes them through the constructor. In Program.cs I register ConexionDb and the S3 client, and the controllers receive them.

**11. ¿Qué diferencia hay entre Singleton, Scoped y Transient? / Singleton vs Scoped vs Transient?**
- ES: Singleton: una instancia para toda la app. Scoped: una por petición HTTP. Transient: una nueva cada vez. ConexionDb es Singleton porque solo guarda la cadena de conexión.
- EN: Singleton: one instance for the whole app. Scoped: one per HTTP request. Transient: a new one every time. ConexionDb is a singleton because it only holds the connection string.

**12. ¿Por qué async/await en la API? / Why async/await in the API?**
- ES: Mientras espera a SQL Server, el hilo queda libre para atender otras peticiones; la API escala mejor.
- EN: While waiting for SQL Server, the thread is freed to serve other requests, so the API scales better.

**13. ¿Cómo manejas los errores? / How do you handle errors?**
- ES: Los procedimientos lanzan THROW con números 50000+. Un middleware en Program.cs los atrapa y responde 400 con un mensaje claro, que Angular muestra en una alerta.
- EN: The procedures use THROW with numbers 50000 and up. A middleware in Program.cs catches them and returns 400 with a clear message, which Angular shows in an alert.

**14. ¿Qué códigos HTTP usas? / Which HTTP status codes do you use?**
- ES: 200 al leer o crear, 204 al actualizar o borrar, 400 por validación o regla de negocio, 404 si no existe.
- EN: 200 for reads and creates, 204 for updates and deletes, 400 for validation or business rules, 404 when not found.

**15. ¿Qué es CORS? / What is CORS?**
- ES: Una regla del navegador que bloquea llamadas a otro origen. La API permite localhost:4200 en desarrollo; en Docker uso nginx como proxy y no hace falta.
- EN: A browser rule that blocks calls to another origin. The API allows localhost:4200 in development; in Docker, nginx acts as a proxy so it isn't needed.

**16. ¿Qué es un componente standalone? / What is a standalone component?**
- ES: Un componente que declara sus propias dependencias en imports y no necesita un NgModule. Es el estándar actual de Angular.
- EN: A component that declares its own dependencies in imports and doesn't need an NgModule. It's the current Angular standard.

**17. ¿Qué son las signals? / What are signals?**
- ES: Valores reactivos: los leo con lista(), los cambio con set(), y Angular actualiza solo lo que depende de ellos. computed() calcula valores derivados, como el total del carrito.
- EN: Reactive values: I read them with list(), change them with set(), and Angular updates only what depends on them. computed() derives values, like the cart total.

**18. ¿Observable o Promise? / Observable or Promise?**
- ES: HttpClient devuelve Observables: son perezosos (no hacen nada hasta subscribe), se pueden cancelar y combinar con operadores de RxJS.
- EN: HttpClient returns Observables: they're lazy (nothing happens until subscribe), cancellable, and composable with RxJS operators.

**19. ¿Por qué un servicio por entidad? / Why one service per entity?**
- ES: Separación de responsabilidades: el componente maneja la vista y el servicio la comunicación HTTP. Si cambia la URL, solo cambio el servicio.
- EN: Separation of concerns: the component handles the view and the service handles HTTP. If the URL changes, I only change the service.

**20. ¿Cómo subes las imágenes? / How do you upload images?**
- ES: Angular envía un FormData; la API valida tipo y tamaño, sube el archivo a S3 con PutObject y guarda la URL en la tabla con un procedimiento.
- EN: Angular sends FormData; the API validates type and size, uploads the file to S3 with PutObject, and saves the URL in the table through a stored procedure.

**21. ¿Qué es Floci y cómo pasarías a AWS real? / What is Floci and how would you move to real AWS?**
- ES: Emula AWS en un contenedor (licencia MIT, puerto 4566, credenciales test/test, sin token). Reemplazó a LocalStack cuando la imagen comunitaria empezó a pedir cuenta. Para AWS real dejo vacía la ServiceUrl, uso un rol IAM, subo las imágenes a ECR, corro los contenedores en EKS o ECS y la base en RDS.
- EN: It emulates AWS in a container (MIT license, port 4566, test/test credentials, no token). It replaced LocalStack when the community image started requiring an account. For real AWS I leave ServiceUrl empty, use an IAM role, push images to ECR, run containers on EKS or ECS, and the database on RDS.

**22. ¿Qué es un Dockerfile multi-stage? / What is a multi-stage Dockerfile?**
- ES: Usa una imagen grande para compilar y copia solo el resultado a una imagen pequeña de ejecución. La imagen final es más liviana y segura.
- EN: It uses a large image to build and copies only the output into a small runtime image. The final image is lighter and more secure.

**23. ¿Diferencia entre imagen y contenedor? / Image vs container?**
- ES: La imagen es la plantilla; el contenedor es esa plantilla ejecutándose.
- EN: The image is the template; the container is that template running.

**24. ¿Cómo sabe Compose el orden de arranque? / How does Compose know the startup order?**
- ES: Con depends_on y condiciones: db-init espera a que SQL Server esté healthy, s3-init espera a Floci, y el backend espera a que db-init y s3-init terminen bien.
- EN: With depends_on and conditions: db-init waits until SQL Server is healthy, s3-init waits for Floci, and the backend waits until db-init and s3-init complete successfully.

**25. ¿Qué es un Pod, un Deployment y un Service? / What are a Pod, a Deployment, and a Service?**
- ES: El Pod corre los contenedores; el Deployment mantiene el número de Pods deseado; el Service da un nombre fijo y reparte el tráfico entre los Pods.
- EN: A Pod runs the containers; a Deployment keeps the desired number of Pods; a Service gives a stable name and load-balances across Pods.

**26. ¿Por qué un PVC para SQL Server? / Why a PVC for SQL Server?**
- ES: Los Pods son temporales; el PersistentVolumeClaim guarda los datos en un disco que sobrevive si el Pod se reinicia.
- EN: Pods are ephemeral; the PersistentVolumeClaim keeps data on a disk that survives Pod restarts.

**27. ¿Para qué sirven las probes? / What are probes for?**
- ES: La readiness indica cuándo el Pod puede recibir tráfico y la liveness reinicia el Pod si deja de responder. Ambas llaman a /api/salud.
- EN: Readiness says when a Pod can receive traffic, and liveness restarts the Pod if it stops responding. Both call /api/salud.

**28. ¿Cómo guardas los secretos? / How do you handle secrets?**
- ES: En local uso .env y un Secret de Kubernetes, solo con contraseñas de demo. En producción usaría AWS Secrets Manager y nunca subiría contraseñas a GitHub.
- EN: Locally I use .env and a Kubernetes Secret with demo passwords only. In production I'd use AWS Secrets Manager and never commit passwords to GitHub.

**29. ¿Qué fue lo más difícil? / What was the hardest part?**
- ES: Mantener stock y totales siempre correctos. Lo resolví con transacciones en SQL y en C#, y probando casos como stock insuficiente, para que la orden no quede a medias.
- EN: Keeping stock and totals always correct. I solved it with transactions in both SQL and C#, and tested cases like insufficient stock so an order is never half-saved.

**30. ¿Qué mejorarías? / What would you improve?**
- ES: Autenticación con JWT, pruebas automáticas, paginación, CI/CD con GitHub Actions y despliegue real en AWS.
- EN: JWT authentication, automated tests, pagination, CI/CD with GitHub Actions, and a real AWS deployment.

---

## 14. Pitch de 2 minutos

### English

> "Hi, I'm Jesus Duarte, a full-stack developer. I'd like to show you
> InventarioPro, an inventory and order-management system I built end to end.
>
> On the front end I used Angular with standalone components and signals,
> plus Bootstrap for a responsive layout. Each entity—categories, suppliers,
> products, customers, and orders—has its own page and its own service that
> talks to the API.
>
> The back end is a C# ASP.NET Core Web API on .NET 10. Controllers call
> SQL Server stored procedures through Dapper, and Swagger documents every
> endpoint. I designed six normalized tables with primary and foreign keys,
> check and unique constraints, and 32 stored procedures for the CRUD.
>
> The most interesting part is the order logic. When you create an order, the
> API opens a transaction, and the stored procedures check stock, copy the
> current price, subtract inventory, and recalculate the total. If any line
> fails, the whole order rolls back, so the data always stays consistent.
>
> Product images are uploaded to Amazon S3 with the AWS SDK. Locally I use
> Floci, a free emulator, so it costs nothing, and moving to real AWS is just a
> configuration change.
>
> Everything is containerized with multi-stage Dockerfiles. One command,
> docker compose up, starts SQL Server, initializes the database, and runs
> the API and the front end. I also wrote Kubernetes manifests with
> deployments, two replicas, services, a persistent volume for the database,
> secrets, and health probes, and I documented how it would deploy to EKS or
> ECS with RDS.
>
> Next, I'd add JWT authentication, automated tests, and a CI/CD pipeline.
> Thank you. I'm happy to walk you through the code."

### Español

> "Hola, soy Jesus Duarte, desarrollador full stack. Les quiero mostrar
> InventarioPro, un sistema de inventario y órdenes que construí de principio a fin.
>
> En el frontend usé Angular con componentes standalone y signals, y Bootstrap
> para un diseño responsive. Cada entidad (categorías, proveedores, productos,
> clientes y órdenes) tiene su página y su servicio que habla con la API.
>
> El backend es una API en C# con ASP.NET Core y .NET 10. Los controladores
> llaman procedimientos almacenados de SQL Server con Dapper, y Swagger
> documenta cada endpoint. Diseñé seis tablas normalizadas con llaves primarias
> y foráneas, restricciones CHECK y UNIQUE, y 32 procedimientos almacenados para el CRUD.
>
> Lo más interesante es la lógica de órdenes. Al crear una orden, la API abre
> una transacción y los procedimientos validan el stock, copian el precio
> actual, descuentan el inventario y recalculan el total. Si una línea falla,
> se deshace toda la orden y los datos siempre quedan consistentes.
>
> Las imágenes de los productos se suben a Amazon S3 con el SDK de AWS. En mi
> PC uso Floci, que es gratis y no pide cuenta, y pasar a AWS real es solo un cambio de configuración.
>
> Todo está en contenedores con Dockerfiles multi-stage. Con un solo comando,
> docker compose up, arranca SQL Server, se crea la base y corren la API y el
> frontend. También escribí manifiestos de Kubernetes con deployments, dos
> réplicas, services, volumen persistente para la base, secrets y probes de
> salud, y documenté cómo se desplegaría en EKS o ECS con RDS.
>
> Como siguiente paso agregaría autenticación JWT, pruebas automáticas y un
> pipeline de CI/CD. Gracias, con gusto les muestro el código."

---

## 15. Ejercicios para practicar

Hacerlos tú mismo es la mejor forma de poder explicarlo en la entrevista:

1. Agrega una columna `Activo BIT NOT NULL DEFAULT 1` a `Cliente` y
   actualiza los procedimientos, el modelo C#, la interfaz TS y el formulario.
2. Crea `usp_Producto_BuscarPorNombre @Texto` con `LIKE` y un endpoint
   `GET /api/productos/buscar?texto=...`.
3. En Swagger, crea una orden con más unidades de las que hay y observa el
   error 400 y que la orden no se guardó.
4. En Kubernetes, borra un Pod del backend (`kubectl delete pod ...`) y mira
   cómo Kubernetes crea otro solo.
5. Cambia `replicas: 2` a `3` en `k8s/05-backend.yaml` y aplica otra vez.
