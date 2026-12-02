/* =============================================================================
   Proyecto     : InventarioPro
   Archivo      : 03-procedimientos.sql
   Autor        : Jesus Duarte
   Fecha        : 2026-12-01
   Descripcion  : Procedimientos almacenados (stored procedures) para el CRUD
                  de cada tabla. La API en C# NUNCA escribe SQL directo: solo
                  llama a estos procedimientos.

   Convencion de nombres:  usp_<Tabla>_<Accion>
       usp_ = "user stored procedure" (procedimiento creado por nosotros)
       Acciones: Listar, ObtenerPorId, Insertar, Actualizar, Eliminar

   Por que procedimientos almacenados:
     1. Seguridad: los parametros (@Nombre, @Precio...) evitan SQL Injection.
     2. Las reglas del negocio (stock, totales) quedan en un solo lugar.
     3. SQL Server guarda el plan de ejecucion y los reutiliza (rapido).

   CREATE OR ALTER: crea el procedimiento o lo reemplaza si ya existe, asi el
   script se puede ejecutar muchas veces.

   Errores de negocio: usamos THROW con numeros >= 50000. La API detecta esos
   numeros y devuelve el mensaje al usuario con un error 400.
   ============================================================================= */

USE InventarioPro;
GO

-- Opciones recomendadas por SQL Server. QUOTED_IDENTIFIER ON es obligatorio
-- para columnas calculadas PERSISTED (OrdenDetalle.Subtotal).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* =============================================================================
   CATEGORIA
   ============================================================================= */

-- Lista todas las categorias ordenadas por nombre.
CREATE OR ALTER PROCEDURE dbo.usp_Categoria_Listar
AS
BEGIN
    SET NOCOUNT ON;  -- evita mensajes "(n filas afectadas)" que no necesitamos
    SELECT CategoriaId, Nombre, Descripcion
    FROM dbo.Categoria
    ORDER BY Nombre;
END
GO

-- Devuelve una sola categoria buscando por su llave primaria.
CREATE OR ALTER PROCEDURE dbo.usp_Categoria_ObtenerPorId
    @CategoriaId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CategoriaId, Nombre, Descripcion
    FROM dbo.Categoria
    WHERE CategoriaId = @CategoriaId;
END
GO

-- Inserta una categoria y devuelve el Id que genero SQL Server.
CREATE OR ALTER PROCEDURE dbo.usp_Categoria_Insertar
    @Nombre      NVARCHAR(100),
    @Descripcion NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Categoria (Nombre, Descripcion)
    VALUES (@Nombre, @Descripcion);

    -- SCOPE_IDENTITY() = ultimo Id generado en ESTE procedimiento.
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS CategoriaId;
END
GO

-- Actualiza nombre y descripcion de una categoria existente.
CREATE OR ALTER PROCEDURE dbo.usp_Categoria_Actualizar
    @CategoriaId INT,
    @Nombre      NVARCHAR(100),
    @Descripcion NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Categoria
    SET Nombre = @Nombre,
        Descripcion = @Descripcion
    WHERE CategoriaId = @CategoriaId;

    SELECT @@ROWCOUNT AS FilasAfectadas;  -- 0 = no existia esa categoria
END
GO

-- Elimina una categoria solo si no tiene productos (regla de la FK).
CREATE OR ALTER PROCEDURE dbo.usp_Categoria_Eliminar
    @CategoriaId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Producto WHERE CategoriaId = @CategoriaId)
        THROW 50001, N'No se puede eliminar: la categoria tiene productos asociados.', 1;

    DELETE FROM dbo.Categoria WHERE CategoriaId = @CategoriaId;
    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

/* =============================================================================
   PROVEEDOR
   ============================================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_Proveedor_Listar
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ProveedorId, Nombre, Telefono, Email, Direccion
    FROM dbo.Proveedor
    ORDER BY Nombre;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Proveedor_ObtenerPorId
    @ProveedorId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ProveedorId, Nombre, Telefono, Email, Direccion
    FROM dbo.Proveedor
    WHERE ProveedorId = @ProveedorId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Proveedor_Insertar
    @Nombre    NVARCHAR(150),
    @Telefono  NVARCHAR(30)  = NULL,
    @Email     NVARCHAR(150) = NULL,
    @Direccion NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Proveedor (Nombre, Telefono, Email, Direccion)
    VALUES (@Nombre, @Telefono, @Email, @Direccion);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS ProveedorId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Proveedor_Actualizar
    @ProveedorId INT,
    @Nombre      NVARCHAR(150),
    @Telefono    NVARCHAR(30)  = NULL,
    @Email       NVARCHAR(150) = NULL,
    @Direccion   NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Proveedor
    SET Nombre = @Nombre,
        Telefono = @Telefono,
        Email = @Email,
        Direccion = @Direccion
    WHERE ProveedorId = @ProveedorId;

    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

-- Igual que categoria: no se borra un proveedor que tiene productos.
CREATE OR ALTER PROCEDURE dbo.usp_Proveedor_Eliminar
    @ProveedorId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Producto WHERE ProveedorId = @ProveedorId)
        THROW 50002, N'No se puede eliminar: el proveedor tiene productos asociados.', 1;

    DELETE FROM dbo.Proveedor WHERE ProveedorId = @ProveedorId;
    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

/* =============================================================================
   PRODUCTO
   ============================================================================= */

-- Lista productos con el NOMBRE de su categoria y proveedor (INNER JOIN).
CREATE OR ALTER PROCEDURE dbo.usp_Producto_Listar
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.ProductoId, p.Nombre, p.Descripcion, p.Precio, p.Stock, p.ImagenUrl,
           p.CategoriaId, c.Nombre AS CategoriaNombre,
           p.ProveedorId, pr.Nombre AS ProveedorNombre
    FROM dbo.Producto p
    INNER JOIN dbo.Categoria c  ON c.CategoriaId  = p.CategoriaId
    INNER JOIN dbo.Proveedor pr ON pr.ProveedorId = p.ProveedorId
    ORDER BY p.Nombre;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_ObtenerPorId
    @ProductoId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.ProductoId, p.Nombre, p.Descripcion, p.Precio, p.Stock, p.ImagenUrl,
           p.CategoriaId, c.Nombre AS CategoriaNombre,
           p.ProveedorId, pr.Nombre AS ProveedorNombre
    FROM dbo.Producto p
    INNER JOIN dbo.Categoria c  ON c.CategoriaId  = p.CategoriaId
    INNER JOIN dbo.Proveedor pr ON pr.ProveedorId = p.ProveedorId
    WHERE p.ProductoId = @ProductoId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_Insertar
    @Nombre      NVARCHAR(150),
    @Descripcion NVARCHAR(500) = NULL,
    @Precio      DECIMAL(10,2),
    @Stock       INT,
    @CategoriaId INT,
    @ProveedorId INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Producto (Nombre, Descripcion, Precio, Stock, CategoriaId, ProveedorId)
    VALUES (@Nombre, @Descripcion, @Precio, @Stock, @CategoriaId, @ProveedorId);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS ProductoId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_Actualizar
    @ProductoId  INT,
    @Nombre      NVARCHAR(150),
    @Descripcion NVARCHAR(500) = NULL,
    @Precio      DECIMAL(10,2),
    @Stock       INT,
    @CategoriaId INT,
    @ProveedorId INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Producto
    SET Nombre = @Nombre,
        Descripcion = @Descripcion,
        Precio = @Precio,
        Stock = @Stock,
        CategoriaId = @CategoriaId,
        ProveedorId = @ProveedorId
    WHERE ProductoId = @ProductoId;

    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

-- Solo cambia la URL de la imagen (se usa despues de subir la foto a S3).
CREATE OR ALTER PROCEDURE dbo.usp_Producto_ActualizarImagen
    @ProductoId INT,
    @ImagenUrl  NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Producto
    SET ImagenUrl = @ImagenUrl
    WHERE ProductoId = @ProductoId;

    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

-- No se borra un producto que ya aparece en alguna orden.
CREATE OR ALTER PROCEDURE dbo.usp_Producto_Eliminar
    @ProductoId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.OrdenDetalle WHERE ProductoId = @ProductoId)
        THROW 50003, N'No se puede eliminar: el producto ya fue vendido en una orden.', 1;

    DELETE FROM dbo.Producto WHERE ProductoId = @ProductoId;
    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

/* =============================================================================
   CLIENTE
   ============================================================================= */

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Listar
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ClienteId, Nombres, Apellidos, Email, Telefono, Direccion
    FROM dbo.Cliente
    ORDER BY Apellidos, Nombres;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_ObtenerPorId
    @ClienteId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ClienteId, Nombres, Apellidos, Email, Telefono, Direccion
    FROM dbo.Cliente
    WHERE ClienteId = @ClienteId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Insertar
    @Nombres   NVARCHAR(100),
    @Apellidos NVARCHAR(100),
    @Email     NVARCHAR(150),
    @Telefono  NVARCHAR(30)  = NULL,
    @Direccion NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Cliente WHERE Email = @Email)
        THROW 50004, N'Ya existe un cliente con ese email.', 1;

    INSERT INTO dbo.Cliente (Nombres, Apellidos, Email, Telefono, Direccion)
    VALUES (@Nombres, @Apellidos, @Email, @Telefono, @Direccion);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS ClienteId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Actualizar
    @ClienteId INT,
    @Nombres   NVARCHAR(100),
    @Apellidos NVARCHAR(100),
    @Email     NVARCHAR(150),
    @Telefono  NVARCHAR(30)  = NULL,
    @Direccion NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- El email puede ser el mismo del cliente, pero no el de OTRO cliente.
    IF EXISTS (SELECT 1 FROM dbo.Cliente WHERE Email = @Email AND ClienteId <> @ClienteId)
        THROW 50004, N'Ya existe un cliente con ese email.', 1;

    UPDATE dbo.Cliente
    SET Nombres = @Nombres,
        Apellidos = @Apellidos,
        Email = @Email,
        Telefono = @Telefono,
        Direccion = @Direccion
    WHERE ClienteId = @ClienteId;

    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Cliente_Eliminar
    @ClienteId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Orden WHERE ClienteId = @ClienteId)
        THROW 50005, N'No se puede eliminar: el cliente tiene ordenes registradas.', 1;

    DELETE FROM dbo.Cliente WHERE ClienteId = @ClienteId;
    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

/* =============================================================================
   ORDEN (encabezado del pedido)
   ============================================================================= */

-- Lista las ordenes con el nombre completo del cliente, la mas nueva primero.
CREATE OR ALTER PROCEDURE dbo.usp_Orden_Listar
AS
BEGIN
    SET NOCOUNT ON;
    SELECT o.OrdenId, o.ClienteId,
           c.Nombres + N' ' + c.Apellidos AS ClienteNombre,
           o.Fecha, o.Estado, o.Total
    FROM dbo.Orden o
    INNER JOIN dbo.Cliente c ON c.ClienteId = o.ClienteId
    ORDER BY o.OrdenId DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Orden_ObtenerPorId
    @OrdenId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT o.OrdenId, o.ClienteId,
           c.Nombres + N' ' + c.Apellidos AS ClienteNombre,
           o.Fecha, o.Estado, o.Total
    FROM dbo.Orden o
    INNER JOIN dbo.Cliente c ON c.ClienteId = o.ClienteId
    WHERE o.OrdenId = @OrdenId;
END
GO

-- Crea el encabezado de la orden (Total empieza en 0; las lineas lo suman).
CREATE OR ALTER PROCEDURE dbo.usp_Orden_Insertar
    @ClienteId INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Orden (ClienteId) VALUES (@ClienteId);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS OrdenId;
END
GO

-- Cambia el estado de la orden: Pendiente, Pagada o Cancelada.
CREATE OR ALTER PROCEDURE dbo.usp_Orden_Actualizar
    @OrdenId INT,
    @Estado  NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Orden
    SET Estado = @Estado
    WHERE OrdenId = @OrdenId;

    SELECT @@ROWCOUNT AS FilasAfectadas;
END
GO

-- Elimina una orden. Primero devuelve al inventario las unidades vendidas y
-- despues borra la orden (sus lineas se borran solas por ON DELETE CASCADE).
-- Todo dentro de una TRANSACCION: o se hace todo, o no se hace nada.
CREATE OR ALTER PROCEDURE dbo.usp_Orden_Eliminar
    @OrdenId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;  -- si algo falla, SQL Server deshace la transaccion

    BEGIN TRANSACTION;

        -- Devolver stock: sumamos a cada producto la cantidad de su linea.
        UPDATE p
        SET p.Stock = p.Stock + d.Cantidad
        FROM dbo.Producto p
        INNER JOIN dbo.OrdenDetalle d ON d.ProductoId = p.ProductoId
        WHERE d.OrdenId = @OrdenId;

        DELETE FROM dbo.Orden WHERE OrdenId = @OrdenId;

    COMMIT TRANSACTION;

    SELECT 1 AS FilasAfectadas;
END
GO

/* =============================================================================
   ORDENDETALLE (lineas del pedido)
   Estos procedimientos mantienen 2 reglas de negocio:
     1. El stock del producto baja al vender y sube al quitar una linea.
     2. El Total de la orden siempre es la suma de sus Subtotales.
   ============================================================================= */

-- Lista las lineas de UNA orden, con el nombre del producto.
CREATE OR ALTER PROCEDURE dbo.usp_OrdenDetalle_Listar
    @OrdenId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.OrdenDetalleId, d.OrdenId, d.ProductoId,
           p.Nombre AS ProductoNombre,
           d.Cantidad, d.PrecioUnitario, d.Subtotal
    FROM dbo.OrdenDetalle d
    INNER JOIN dbo.Producto p ON p.ProductoId = d.ProductoId
    WHERE d.OrdenId = @OrdenId
    ORDER BY d.OrdenDetalleId;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_OrdenDetalle_ObtenerPorId
    @OrdenDetalleId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT d.OrdenDetalleId, d.OrdenId, d.ProductoId,
           p.Nombre AS ProductoNombre,
           d.Cantidad, d.PrecioUnitario, d.Subtotal
    FROM dbo.OrdenDetalle d
    INNER JOIN dbo.Producto p ON p.ProductoId = d.ProductoId
    WHERE d.OrdenDetalleId = @OrdenDetalleId;
END
GO

-- Agrega una linea: valida stock, copia el precio actual, descuenta el stock
-- y recalcula el total de la orden.
CREATE OR ALTER PROCEDURE dbo.usp_OrdenDetalle_Insertar
    @OrdenId    INT,
    @ProductoId INT,
    @Cantidad   INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Precio DECIMAL(10,2);
    DECLARE @Stock  INT;

    -- Leemos precio y stock actuales del producto.
    SELECT @Precio = Precio, @Stock = Stock
    FROM dbo.Producto
    WHERE ProductoId = @ProductoId;

    IF @Precio IS NULL
        THROW 50006, N'El producto no existe.', 1;

    IF @Stock < @Cantidad
        THROW 50007, N'Stock insuficiente para el producto seleccionado.', 1;

    BEGIN TRANSACTION;

        INSERT INTO dbo.OrdenDetalle (OrdenId, ProductoId, Cantidad, PrecioUnitario)
        VALUES (@OrdenId, @ProductoId, @Cantidad, @Precio);

        DECLARE @NuevoId INT = CAST(SCOPE_IDENTITY() AS INT);

        UPDATE dbo.Producto
        SET Stock = Stock - @Cantidad
        WHERE ProductoId = @ProductoId;

        -- ISNULL(...,0) por si la orden quedara sin lineas.
        UPDATE dbo.Orden
        SET Total = ISNULL((SELECT SUM(Subtotal) FROM dbo.OrdenDetalle WHERE OrdenId = @OrdenId), 0)
        WHERE OrdenId = @OrdenId;

    COMMIT TRANSACTION;

    SELECT @NuevoId AS OrdenDetalleId;
END
GO

-- Cambia la cantidad de una linea y ajusta el stock por la DIFERENCIA.
-- Ejemplo: antes 2, ahora 5 -> se descuentan 3 unidades mas.
CREATE OR ALTER PROCEDURE dbo.usp_OrdenDetalle_Actualizar
    @OrdenDetalleId INT,
    @Cantidad       INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OrdenId INT, @ProductoId INT, @CantidadAnterior INT, @Stock INT;

    SELECT @OrdenId = d.OrdenId, @ProductoId = d.ProductoId,
           @CantidadAnterior = d.Cantidad, @Stock = p.Stock
    FROM dbo.OrdenDetalle d
    INNER JOIN dbo.Producto p ON p.ProductoId = d.ProductoId
    WHERE d.OrdenDetalleId = @OrdenDetalleId;

    IF @OrdenId IS NULL
        THROW 50008, N'La linea de la orden no existe.', 1;

    DECLARE @Diferencia INT = @Cantidad - @CantidadAnterior;

    IF @Diferencia > @Stock
        THROW 50007, N'Stock insuficiente para el producto seleccionado.', 1;

    BEGIN TRANSACTION;

        UPDATE dbo.OrdenDetalle
        SET Cantidad = @Cantidad
        WHERE OrdenDetalleId = @OrdenDetalleId;

        UPDATE dbo.Producto
        SET Stock = Stock - @Diferencia
        WHERE ProductoId = @ProductoId;

        UPDATE dbo.Orden
        SET Total = ISNULL((SELECT SUM(Subtotal) FROM dbo.OrdenDetalle WHERE OrdenId = @OrdenId), 0)
        WHERE OrdenId = @OrdenId;

    COMMIT TRANSACTION;

    SELECT 1 AS FilasAfectadas;
END
GO

-- Quita una linea: devuelve el stock y recalcula el total.
CREATE OR ALTER PROCEDURE dbo.usp_OrdenDetalle_Eliminar
    @OrdenDetalleId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OrdenId INT, @ProductoId INT, @Cantidad INT;

    SELECT @OrdenId = OrdenId, @ProductoId = ProductoId, @Cantidad = Cantidad
    FROM dbo.OrdenDetalle
    WHERE OrdenDetalleId = @OrdenDetalleId;

    IF @OrdenId IS NULL
        THROW 50008, N'La linea de la orden no existe.', 1;

    BEGIN TRANSACTION;

        DELETE FROM dbo.OrdenDetalle WHERE OrdenDetalleId = @OrdenDetalleId;

        UPDATE dbo.Producto
        SET Stock = Stock + @Cantidad
        WHERE ProductoId = @ProductoId;

        UPDATE dbo.Orden
        SET Total = ISNULL((SELECT SUM(Subtotal) FROM dbo.OrdenDetalle WHERE OrdenId = @OrdenId), 0)
        WHERE OrdenId = @OrdenId;

    COMMIT TRANSACTION;

    SELECT 1 AS FilasAfectadas;
END
GO

/* =============================================================================
   DASHBOARD
   Un solo procedimiento que devuelve los numeros de la pantalla principal.
   ============================================================================= */
CREATE OR ALTER PROCEDURE dbo.usp_Dashboard_Resumen
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        (SELECT COUNT(*) FROM dbo.Categoria)                          AS TotalCategorias,
        (SELECT COUNT(*) FROM dbo.Proveedor)                          AS TotalProveedores,
        (SELECT COUNT(*) FROM dbo.Producto)                           AS TotalProductos,
        (SELECT COUNT(*) FROM dbo.Cliente)                            AS TotalClientes,
        (SELECT COUNT(*) FROM dbo.Orden)                              AS TotalOrdenes,
        (SELECT ISNULL(SUM(Total), 0) FROM dbo.Orden
          WHERE Estado <> N'Cancelada')                               AS VentasTotales,
        (SELECT COUNT(*) FROM dbo.Producto WHERE Stock < 5)           AS ProductosBajoStock;
END
GO

PRINT 'Procedimientos almacenados creados/actualizados.';
GO
