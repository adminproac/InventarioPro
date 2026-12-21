/* =============================================================================
   Proyecto     : InventarioPro
   Archivo      : 02-crear-tablas.sql
   Autor        : Jesus Duarte
   Fecha        : 2026-12-01
   Descripcion  : Crea las 6 tablas del sistema con sus llaves primarias (PK),
                  llaves foraneas (FK) y restricciones (CHECK, UNIQUE, DEFAULT).

   Modelo (relaciones):
     Categoria   1 ---- N  Producto      (una categoria tiene muchos productos)
     Proveedor   1 ---- N  Producto      (un proveedor surte muchos productos)
     Cliente     1 ---- N  Orden         (un cliente hace muchas ordenes)
     Orden       1 ---- N  OrdenDetalle  (una orden tiene muchas lineas)
     Producto    1 ---- N  OrdenDetalle  (un producto aparece en muchas lineas)

   Notas:
     - Cada tabla usa una llave primaria numerica IDENTITY(1,1): SQL Server
       genera el numero automaticamente (1, 2, 3...).
     - Las tablas solo se crean si no existen (IF OBJECT_ID ... IS NULL), para
       que el script se pueda ejecutar cada vez que arranca Docker sin borrar
       los datos.
     - El orden de creacion importa: primero las tablas "padre" (Categoria,
       Proveedor, Cliente) y despues las "hijas" que las referencian.
   ============================================================================= */

USE InventarioPro;
GO

-- Opciones recomendadas por SQL Server. QUOTED_IDENTIFIER ON es obligatorio
-- para columnas calculadas PERSISTED (OrdenDetalle.Subtotal).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* -----------------------------------------------------------------------------
   Tabla: Categoria
   Guarda los grupos de productos (ej. Electronica, Oficina).
   - PK_Categoria       : llave primaria.
   - UQ_Categoria_Nombre: no se permiten dos categorias con el mismo nombre.
   ----------------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.Categoria', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Categoria
    (
        CategoriaId  INT IDENTITY(1,1) NOT NULL,
        Nombre       NVARCHAR(100)     NOT NULL,
        Descripcion  NVARCHAR(250)     NULL,
        CONSTRAINT PK_Categoria PRIMARY KEY (CategoriaId),
        CONSTRAINT UQ_Categoria_Nombre UNIQUE (Nombre)
    );
END
GO

/* -----------------------------------------------------------------------------
   Tabla: Proveedor
   Empresas que nos venden los productos.
   ----------------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.Proveedor', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Proveedor
    (
        ProveedorId  INT IDENTITY(1,1) NOT NULL,
        Nombre       NVARCHAR(150)     NOT NULL,
        Telefono     NVARCHAR(30)      NULL,
        Email        NVARCHAR(150)     NULL,
        Direccion    NVARCHAR(250)     NULL,
        CONSTRAINT PK_Proveedor PRIMARY KEY (ProveedorId)
    );
END
GO

/* -----------------------------------------------------------------------------
   Tabla: Producto
   Articulos del inventario.
   - FK_Producto_Categoria : cada producto pertenece a UNA categoria.
   - FK_Producto_Proveedor : cada producto tiene UN proveedor.
   - CK_Producto_Precio    : el precio no puede ser negativo.
   - CK_Producto_Stock     : el stock (unidades disponibles) no puede ser negativo.
   - ImagenUrl             : direccion de la foto guardada en S3 (Floci en local).
   ----------------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.Producto', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Producto
    (
        ProductoId   INT IDENTITY(1,1) NOT NULL,
        Nombre       NVARCHAR(150)     NOT NULL,
        Descripcion  NVARCHAR(500)     NULL,
        Precio       DECIMAL(10,2)     NOT NULL,
        Stock        INT               NOT NULL CONSTRAINT DF_Producto_Stock DEFAULT (0),
        ImagenUrl    NVARCHAR(500)     NULL,
        CategoriaId  INT               NOT NULL,
        ProveedorId  INT               NOT NULL,
        CONSTRAINT PK_Producto PRIMARY KEY (ProductoId),
        CONSTRAINT FK_Producto_Categoria FOREIGN KEY (CategoriaId)
            REFERENCES dbo.Categoria (CategoriaId),
        CONSTRAINT FK_Producto_Proveedor FOREIGN KEY (ProveedorId)
            REFERENCES dbo.Proveedor (ProveedorId),
        CONSTRAINT CK_Producto_Precio CHECK (Precio >= 0),
        CONSTRAINT CK_Producto_Stock  CHECK (Stock >= 0)
    );
END
GO

/* -----------------------------------------------------------------------------
   Tabla: Cliente
   Personas que compran.
   - UQ_Cliente_Email: no se repite el correo entre clientes.
   ----------------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.Cliente', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Cliente
    (
        ClienteId  INT IDENTITY(1,1) NOT NULL,
        Nombres    NVARCHAR(100)     NOT NULL,
        Apellidos  NVARCHAR(100)     NOT NULL,
        Email      NVARCHAR(150)     NOT NULL,
        Telefono   NVARCHAR(30)      NULL,
        Direccion  NVARCHAR(250)     NULL,
        CONSTRAINT PK_Cliente PRIMARY KEY (ClienteId),
        CONSTRAINT UQ_Cliente_Email UNIQUE (Email)
    );
END
GO

/* -----------------------------------------------------------------------------
   Tabla: Orden
   Encabezado de un pedido (quien compra, cuando, estado y total).
   - FK_Orden_Cliente : cada orden pertenece a UN cliente.
   - DF_Orden_Fecha   : si no se envia fecha, se usa la fecha/hora actual.
   - CK_Orden_Estado  : solo se permiten 3 estados.
   - Total            : lo recalculan los procedimientos de OrdenDetalle.
   ----------------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.Orden', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Orden
    (
        OrdenId    INT IDENTITY(1,1) NOT NULL,
        ClienteId  INT               NOT NULL,
        Fecha      DATETIME2(0)      NOT NULL CONSTRAINT DF_Orden_Fecha  DEFAULT (SYSDATETIME()),
        Estado     NVARCHAR(20)      NOT NULL CONSTRAINT DF_Orden_Estado DEFAULT (N'Pendiente'),
        Total      DECIMAL(12,2)     NOT NULL CONSTRAINT DF_Orden_Total  DEFAULT (0),
        CONSTRAINT PK_Orden PRIMARY KEY (OrdenId),
        CONSTRAINT FK_Orden_Cliente FOREIGN KEY (ClienteId)
            REFERENCES dbo.Cliente (ClienteId),
        CONSTRAINT CK_Orden_Estado CHECK (Estado IN (N'Pendiente', N'Pagada', N'Cancelada'))
    );
END
GO

/* -----------------------------------------------------------------------------
   Tabla: OrdenDetalle
   Cada linea de una orden: que producto, cuantas unidades y a que precio.
   - FK_OrdenDetalle_Orden    : ON DELETE CASCADE -> si se borra la orden,
                                SQL Server borra solo sus lineas.
   - FK_OrdenDetalle_Producto : no se puede borrar un producto que ya se vendio.
   - PrecioUnitario           : se copia el precio del producto al momento de
                                vender (si el precio cambia despues, la orden
                                vieja conserva el precio original).
   - Subtotal                 : columna CALCULADA (Cantidad * PrecioUnitario).
   ----------------------------------------------------------------------------- */
IF OBJECT_ID(N'dbo.OrdenDetalle', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.OrdenDetalle
    (
        OrdenDetalleId  INT IDENTITY(1,1) NOT NULL,
        OrdenId         INT               NOT NULL,
        ProductoId      INT               NOT NULL,
        Cantidad        INT               NOT NULL,
        PrecioUnitario  DECIMAL(10,2)     NOT NULL,
        Subtotal        AS (Cantidad * PrecioUnitario) PERSISTED,
        CONSTRAINT PK_OrdenDetalle PRIMARY KEY (OrdenDetalleId),
        CONSTRAINT FK_OrdenDetalle_Orden FOREIGN KEY (OrdenId)
            REFERENCES dbo.Orden (OrdenId) ON DELETE CASCADE,
        CONSTRAINT FK_OrdenDetalle_Producto FOREIGN KEY (ProductoId)
            REFERENCES dbo.Producto (ProductoId),
        CONSTRAINT CK_OrdenDetalle_Cantidad CHECK (Cantidad > 0)
    );
END
GO

PRINT 'Tablas verificadas/creadas correctamente.';
GO
