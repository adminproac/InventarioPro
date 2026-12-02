// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Controllers/ClientesController.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: CRUD de Clientes. Llama a los procedimientos usp_Cliente_*.
// =============================================================================
using System.Data;
using Dapper;
using InventarioPro.Api.Datos;
using InventarioPro.Api.Models;
using Microsoft.AspNetCore.Mvc;

namespace InventarioPro.Api.Controllers;

[ApiController]
[Route("api/clientes")]
public class ClientesController : ControllerBase
{
    private readonly ConexionDb _db;

    public ClientesController(ConexionDb db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<IActionResult> Listar()
    {
        using var conexion = _db.Crear();
        var clientes = await conexion.QueryAsync<Cliente>(
            "dbo.usp_Cliente_Listar",
            commandType: CommandType.StoredProcedure);
        return Ok(clientes);
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> ObtenerPorId(int id)
    {
        using var conexion = _db.Crear();
        var cliente = await conexion.QueryFirstOrDefaultAsync<Cliente>(
            "dbo.usp_Cliente_ObtenerPorId",
            new { ClienteId = id },
            commandType: CommandType.StoredProcedure);

        if (cliente == null) return NotFound();
        return Ok(cliente);
    }

    [HttpPost]
    public async Task<IActionResult> Insertar(Cliente cliente)
    {
        using var conexion = _db.Crear();
        var nuevoId = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Cliente_Insertar",
            new { cliente.Nombres, cliente.Apellidos, cliente.Email, cliente.Telefono, cliente.Direccion },
            commandType: CommandType.StoredProcedure);
        return Ok(new { id = nuevoId });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Actualizar(int id, Cliente cliente)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Cliente_Actualizar",
            new { ClienteId = id, cliente.Nombres, cliente.Apellidos, cliente.Email, cliente.Telefono, cliente.Direccion },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Eliminar(int id)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Cliente_Eliminar",
            new { ClienteId = id },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }
}
