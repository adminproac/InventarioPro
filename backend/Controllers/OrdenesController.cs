// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Controllers/OrdenesController.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Ordenes (encabezado) y sus lineas (OrdenDetalle).
//   GET    /api/ordenes                     -> lista de ordenes
//   GET    /api/ordenes/{id}                -> una orden con sus lineas
//   POST   /api/ordenes                     -> crea orden + lineas (TRANSACCION)
//   PUT    /api/ordenes/{id}/estado         -> cambia el estado
//   DELETE /api/ordenes/{id}                -> elimina (devuelve el stock)
//   GET    /api/ordenes/{id}/detalles       -> lineas de una orden
//   POST   /api/ordenes/{id}/detalles       -> agrega una linea
//   PUT    /api/ordenes/detalles/{detalleId}  -> cambia la cantidad de una linea
//   DELETE /api/ordenes/detalles/{detalleId}  -> quita una linea
// =============================================================================
using System.Data;
using Dapper;
using InventarioPro.Api.Datos;
using InventarioPro.Api.Models;
using Microsoft.AspNetCore.Mvc;

namespace InventarioPro.Api.Controllers;

[ApiController]
[Route("api/ordenes")]
public class OrdenesController : ControllerBase
{
    private readonly ConexionDb _db;

    public OrdenesController(ConexionDb db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<IActionResult> Listar()
    {
        using var conexion = _db.Crear();
        var ordenes = await conexion.QueryAsync<Orden>(
            "dbo.usp_Orden_Listar",
            commandType: CommandType.StoredProcedure);
        return Ok(ordenes);
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> ObtenerPorId(int id)
    {
        using var conexion = _db.Crear();
        var orden = await conexion.QueryFirstOrDefaultAsync<Orden>(
            "dbo.usp_Orden_ObtenerPorId",
            new { OrdenId = id },
            commandType: CommandType.StoredProcedure);

        if (orden == null) return NotFound();

        // Llenamos tambien las lineas de la orden.
        var detalles = await conexion.QueryAsync<OrdenDetalle>(
            "dbo.usp_OrdenDetalle_Listar",
            new { OrdenId = id },
            commandType: CommandType.StoredProcedure);
        orden.Detalles = detalles.ToList();

        return Ok(orden);
    }

    // Crea la orden completa. Usamos una TRANSACCION: si una linea falla
    // (por ejemplo, no hay stock), se deshace TODO y no queda una orden a medias.
    [HttpPost]
    public async Task<IActionResult> Crear(OrdenCrear datos)
    {
        using var conexion = _db.Crear();
        await conexion.OpenAsync();
        using var transaccion = conexion.BeginTransaction();

        // 1. Encabezado
        var ordenId = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Orden_Insertar",
            new { datos.ClienteId },
            transaction: transaccion,
            commandType: CommandType.StoredProcedure);

        // 2. Una llamada por cada linea (el SP valida stock y suma el total)
        foreach (var linea in datos.Detalles)
        {
            await conexion.ExecuteAsync(
                "dbo.usp_OrdenDetalle_Insertar",
                new { OrdenId = ordenId, linea.ProductoId, linea.Cantidad },
                transaction: transaccion,
                commandType: CommandType.StoredProcedure);
        }

        // 3. Si llegamos aqui, todo salio bien: confirmamos.
        //    Si hubo un error, "using" deshace la transaccion automaticamente.
        transaccion.Commit();

        return Ok(new { id = ordenId });
    }

    [HttpPut("{id:int}/estado")]
    public async Task<IActionResult> CambiarEstado(int id, CambioEstado cambio)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Orden_Actualizar",
            new { OrdenId = id, cambio.Estado },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Eliminar(int id)
    {
        using var conexion = _db.Crear();
        await conexion.ExecuteAsync(
            "dbo.usp_Orden_Eliminar",
            new { OrdenId = id },
            commandType: CommandType.StoredProcedure);
        return NoContent();
    }

    // ----------------------- Lineas (OrdenDetalle) -----------------------

    [HttpGet("{id:int}/detalles")]
    public async Task<IActionResult> ListarDetalles(int id)
    {
        using var conexion = _db.Crear();
        var detalles = await conexion.QueryAsync<OrdenDetalle>(
            "dbo.usp_OrdenDetalle_Listar",
            new { OrdenId = id },
            commandType: CommandType.StoredProcedure);
        return Ok(detalles);
    }

    [HttpPost("{id:int}/detalles")]
    public async Task<IActionResult> AgregarDetalle(int id, LineaOrden linea)
    {
        using var conexion = _db.Crear();
        var nuevoId = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_OrdenDetalle_Insertar",
            new { OrdenId = id, linea.ProductoId, linea.Cantidad },
            commandType: CommandType.StoredProcedure);
        return Ok(new { id = nuevoId });
    }

    [HttpPut("detalles/{detalleId:int}")]
    public async Task<IActionResult> ActualizarDetalle(int detalleId, CambioCantidad cambio)
    {
        using var conexion = _db.Crear();
        await conexion.ExecuteAsync(
            "dbo.usp_OrdenDetalle_Actualizar",
            new { OrdenDetalleId = detalleId, cambio.Cantidad },
            commandType: CommandType.StoredProcedure);
        return NoContent();
    }

    [HttpDelete("detalles/{detalleId:int}")]
    public async Task<IActionResult> EliminarDetalle(int detalleId)
    {
        using var conexion = _db.Crear();
        await conexion.ExecuteAsync(
            "dbo.usp_OrdenDetalle_Eliminar",
            new { OrdenDetalleId = detalleId },
            commandType: CommandType.StoredProcedure);
        return NoContent();
    }
}
