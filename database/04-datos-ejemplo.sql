/* =============================================================================
   Proyecto     : InventarioPro
   Archivo      : 04-datos-ejemplo.sql
   Autor        : Jesus Duarte
   Fecha        : 2026-12-01
   Descripcion  : Inserta datos de ejemplo para que la aplicacion no arranque
                  vacia. Usa los MISMOS procedimientos almacenados que usa la
                  API, asi tambien sirve como prueba de que funcionan.
                  Solo inserta si la tabla Categoria esta vacia (no duplica
                  datos cuando Docker se reinicia).
   ============================================================================= */

USE InventarioPro;
GO

-- Opciones recomendadas por SQL Server. QUOTED_IDENTIFIER ON es obligatorio
-- para columnas calculadas PERSISTED (OrdenDetalle.Subtotal).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Categoria)
BEGIN
    PRINT 'Insertando datos de ejemplo...';

    -- Categorias (Id 1, 2, 3)
    EXEC dbo.usp_Categoria_Insertar @Nombre = N'Electronica', @Descripcion = N'Computadores, monitores y accesorios';
    EXEC dbo.usp_Categoria_Insertar @Nombre = N'Oficina',     @Descripcion = N'Papeleria y muebles de oficina';
    EXEC dbo.usp_Categoria_Insertar @Nombre = N'Hogar',       @Descripcion = N'Articulos para la casa';

    -- Proveedores (Id 1, 2)
    EXEC dbo.usp_Proveedor_Insertar @Nombre = N'TecnoSupply LLC', @Telefono = N'404-555-0101',
         @Email = N'ventas@tecnosupply.com', @Direccion = N'100 Peachtree St, Atlanta, GA';
    EXEC dbo.usp_Proveedor_Insertar @Nombre = N'OfiMundo S.A.',   @Telefono = N'404-555-0202',
         @Email = N'contacto@ofimundo.com',  @Direccion = N'250 Spring St, Atlanta, GA';

    -- Productos (Id 1..5)
    EXEC dbo.usp_Producto_Insertar @Nombre = N'Laptop 14 pulgadas', @Descripcion = N'16 GB RAM, 512 GB SSD',
         @Precio = 899.99, @Stock = 10, @CategoriaId = 1, @ProveedorId = 1;
    EXEC dbo.usp_Producto_Insertar @Nombre = N'Monitor 27 pulgadas', @Descripcion = N'Resolucion 2K',
         @Precio = 249.50, @Stock = 15, @CategoriaId = 1, @ProveedorId = 1;
    EXEC dbo.usp_Producto_Insertar @Nombre = N'Mouse inalambrico', @Descripcion = N'Bluetooth',
         @Precio = 19.99, @Stock = 50, @CategoriaId = 1, @ProveedorId = 1;
    EXEC dbo.usp_Producto_Insertar @Nombre = N'Silla ergonomica', @Descripcion = N'Soporte lumbar',
         @Precio = 189.00, @Stock = 4, @CategoriaId = 2, @ProveedorId = 2;
    EXEC dbo.usp_Producto_Insertar @Nombre = N'Resma de papel', @Descripcion = N'500 hojas tamano carta',
         @Precio = 6.75, @Stock = 100, @CategoriaId = 2, @ProveedorId = 2;

    -- Clientes (Id 1, 2)
    EXEC dbo.usp_Cliente_Insertar @Nombres = N'Maria', @Apellidos = N'Lopez',
         @Email = N'maria.lopez@correo.com', @Telefono = N'678-555-1111', @Direccion = N'Marietta, GA';
    EXEC dbo.usp_Cliente_Insertar @Nombres = N'John', @Apellidos = N'Smith',
         @Email = N'john.smith@mail.com', @Telefono = N'770-555-2222', @Direccion = N'Decatur, GA';

    -- Una orden de ejemplo para Maria con 2 lineas.
    -- Los procedimientos descuentan stock y calculan el total solos.
    EXEC dbo.usp_Orden_Insertar @ClienteId = 1;                                   -- Orden 1
    EXEC dbo.usp_OrdenDetalle_Insertar @OrdenId = 1, @ProductoId = 1, @Cantidad = 1;
    EXEC dbo.usp_OrdenDetalle_Insertar @OrdenId = 1, @ProductoId = 3, @Cantidad = 2;

    PRINT 'Datos de ejemplo insertados.';
END
ELSE
BEGIN
    PRINT 'Ya existen datos. No se insertan datos de ejemplo.';
END
GO
