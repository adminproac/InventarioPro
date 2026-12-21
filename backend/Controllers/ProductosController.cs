// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Controllers/ProductosController.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: CRUD de Productos + subida de imagen a S3.
//   GET    /api/productos              -> lista (con nombre de categoria/proveedor)
//   GET    /api/productos/{id}         -> obtiene uno
//   POST   /api/productos              -> crea
//   PUT    /api/productos/{id}         -> actualiza
//   DELETE /api/productos/{id}         -> elimina
//   POST   /api/productos/{id}/imagen  -> sube una foto a S3 y guarda la URL
//
// S3 es el servicio de AWS para guardar archivos. En la PC usamos Floci,
// que imita S3 gratis (sin cuenta ni token). El codigo es el mismo que para
// AWS real; solo cambia la URL del servicio (variable S3__ServiceUrl).
// =============================================================================
using System.Data;
using Amazon.S3;
using Amazon.S3.Model;
using Amazon.S3.Util;
using Dapper;
using InventarioPro.Api.Datos;
using InventarioPro.Api.Models;
using Microsoft.AspNetCore.Mvc;

namespace InventarioPro.Api.Controllers;

[ApiController]
[Route("api/productos")]
public class ProductosController : ControllerBase
{
    private readonly ConexionDb _db;
    private readonly IAmazonS3 _s3;
    private readonly IConfiguration _configuracion;

    public ProductosController(ConexionDb db, IAmazonS3 s3, IConfiguration configuracion)
    {
        _db = db;
        _s3 = s3;
        _configuracion = configuracion;
    }

    [HttpGet]
    public async Task<IActionResult> Listar()
    {
        using var conexion = _db.Crear();
        var productos = await conexion.QueryAsync<Producto>(
            "dbo.usp_Producto_Listar",
            commandType: CommandType.StoredProcedure);
        return Ok(productos);
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> ObtenerPorId(int id)
    {
        using var conexion = _db.Crear();
        var producto = await conexion.QueryFirstOrDefaultAsync<Producto>(
            "dbo.usp_Producto_ObtenerPorId",
            new { ProductoId = id },
            commandType: CommandType.StoredProcedure);

        if (producto == null) return NotFound();
        return Ok(producto);
    }

    [HttpPost]
    public async Task<IActionResult> Insertar(Producto producto)
    {
        using var conexion = _db.Crear();
        var nuevoId = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Producto_Insertar",
            new
            {
                producto.Nombre,
                producto.Descripcion,
                producto.Precio,
                producto.Stock,
                producto.CategoriaId,
                producto.ProveedorId
            },
            commandType: CommandType.StoredProcedure);
        return Ok(new { id = nuevoId });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Actualizar(int id, Producto producto)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Producto_Actualizar",
            new
            {
                ProductoId = id,
                producto.Nombre,
                producto.Descripcion,
                producto.Precio,
                producto.Stock,
                producto.CategoriaId,
                producto.ProveedorId
            },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Eliminar(int id)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Producto_Eliminar",
            new { ProductoId = id },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }

    // Recibe un archivo (multipart/form-data, campo "archivo"), lo guarda en el
    // bucket de S3 y guarda la URL publica en la columna Producto.ImagenUrl.
    [HttpPost("{id:int}/imagen")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> SubirImagen(int id, IFormFile archivo)
    {
        // 1. Validaciones simples: que sea imagen y maximo 5 MB.
        if (archivo == null || archivo.Length == 0)
            return BadRequest(new { mensaje = "Debe enviar un archivo." });
        if (!archivo.ContentType.StartsWith("image/"))
            return BadRequest(new { mensaje = "El archivo debe ser una imagen." });
        if (archivo.Length > 5 * 1024 * 1024)
            return BadRequest(new { mensaje = "La imagen no puede pasar de 5 MB." });

        var bucket = _configuracion["S3:Bucket"]!;
        var urlPublica = _configuracion["S3:PublicUrl"]!;

        // 2. Si el bucket no existe (primera vez), lo creamos.
        if (!await AmazonS3Util.DoesS3BucketExistV2Async(_s3, bucket))
        {
            await _s3.PutBucketAsync(new PutBucketRequest { BucketName = bucket });
        }

        // 3. Nombre unico del archivo dentro del bucket, ej: productos/3-<guid>.jpg
        var extension = Path.GetExtension(archivo.FileName);
        var clave = $"productos/{id}-{Guid.NewGuid()}{extension}";

        // 4. Subimos el archivo a S3.
        using (var contenido = archivo.OpenReadStream())
        {
            await _s3.PutObjectAsync(new PutObjectRequest
            {
                BucketName = bucket,
                Key = clave,
                InputStream = contenido,
                ContentType = archivo.ContentType
            });
        }

        // 5. Guardamos la URL en la base de datos.
        var imagenUrl = $"{urlPublica}/{bucket}/{clave}";
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Producto_ActualizarImagen",
            new { ProductoId = id, ImagenUrl = imagenUrl },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return Ok(new { imagenUrl });
    }
}
