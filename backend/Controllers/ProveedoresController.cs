// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Controllers/ProveedoresController.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: CRUD de Proveedores. Mismo patron que CategoriasController:
//              cada metodo llama a un procedimiento usp_Proveedor_*.
// =============================================================================
using System.Data;
using Dapper;
using InventarioPro.Api.Datos;
using InventarioPro.Api.Models;
using Microsoft.AspNetCore.Mvc;

namespace InventarioPro.Api.Controllers;

[ApiController]
[Route("api/proveedores")]
public class ProveedoresController : ControllerBase
{
    private readonly ConexionDb _db;

    public ProveedoresController(ConexionDb db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<IActionResult> Listar()
    {
        using var conexion = _db.Crear();
        var proveedores = await conexion.QueryAsync<Proveedor>(
            "dbo.usp_Proveedor_Listar",
            commandType: CommandType.StoredProcedure);
        return Ok(proveedores);
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> ObtenerPorId(int id)
    {
        using var conexion = _db.Crear();
        var proveedor = await conexion.QueryFirstOrDefaultAsync<Proveedor>(
            "dbo.usp_Proveedor_ObtenerPorId",
            new { ProveedorId = id },
            commandType: CommandType.StoredProcedure);

        if (proveedor == null) return NotFound();
        return Ok(proveedor);
    }

    [HttpPost]
    public async Task<IActionResult> Insertar(Proveedor proveedor)
    {
        using var conexion = _db.Crear();
        var nuevoId = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Proveedor_Insertar",
            new { proveedor.Nombre, proveedor.Telefono, proveedor.Email, proveedor.Direccion },
            commandType: CommandType.StoredProcedure);
        return Ok(new { id = nuevoId });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Actualizar(int id, Proveedor proveedor)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Proveedor_Actualizar",
            new { ProveedorId = id, proveedor.Nombre, proveedor.Telefono, proveedor.Email, proveedor.Direccion },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Eliminar(int id)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Proveedor_Eliminar",
            new { ProveedorId = id },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }
}
