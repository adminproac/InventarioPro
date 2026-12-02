// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Controllers/DashboardController.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: GET /api/dashboard -> numeros para la pantalla principal.
// =============================================================================
using System.Data;
using Dapper;
using InventarioPro.Api.Datos;
using InventarioPro.Api.Models;
using Microsoft.AspNetCore.Mvc;

namespace InventarioPro.Api.Controllers;

[ApiController]
[Route("api/dashboard")]
public class DashboardController : ControllerBase
{
    private readonly ConexionDb _db;

    public DashboardController(ConexionDb db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<IActionResult> Obtener()
    {
        using var conexion = _db.Crear();
        var resumen = await conexion.QueryFirstAsync<Resumen>(
            "dbo.usp_Dashboard_Resumen",
            commandType: CommandType.StoredProcedure);
        return Ok(resumen);
    }
}
