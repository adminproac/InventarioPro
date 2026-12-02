/* =============================================================================
   Proyecto     : InventarioPro
   Archivo      : 01-crear-base.sql
   Autor        : Jesus Duarte
   Fecha        : 2026-12-01
   Descripcion  : Crea la base de datos "InventarioPro" en SQL Server.
                  El script se puede ejecutar varias veces sin error: solo crea
                  la base si todavia no existe.
   ============================================================================= */

-- Siempre empezamos en la base "master", que es la base del sistema
-- desde donde se crean las demas bases de datos.
USE master;
GO

-- DB_ID devuelve NULL cuando la base no existe. Asi evitamos el error
-- "la base de datos ya existe" si el contenedor se reinicia.
IF DB_ID(N'InventarioPro') IS NULL
BEGIN
    CREATE DATABASE InventarioPro;
    PRINT 'Base de datos InventarioPro creada.';
END
ELSE
BEGIN
    PRINT 'La base de datos InventarioPro ya existe. No se hace nada.';
END
GO
