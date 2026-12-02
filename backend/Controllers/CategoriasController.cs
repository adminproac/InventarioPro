// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Controllers/CategoriasController.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Endpoints REST del CRUD de Categorias.
//   GET    /api/categorias        -> lista todas
//   GET    /api/categorias/{id}   -> obtiene una
//   POST   /api/categorias        -> crea
//   PUT    /api/categorias/{id}   -> actualiza
//   DELETE /api/categorias/{id}   -> elimina
// Cada metodo abre una conexion y llama a UN procedimiento almacenado
// usando Dapper (una libreria pequena que convierte filas en objetos C#).
// =============================================================================
using System.Data;
using Dapper;
using InventarioPro.Api.Datos;
using InventarioPro.Api.Models;
using Microsoft.AspNetCore.Mvc;

namespace InventarioPro.Api.Controllers;

[ApiController]                 // activa validacion automatica y respuestas 400
[Route("api/categorias")]       // ruta base de este controlador
public class CategoriasController : ControllerBase
{
    private readonly ConexionDb _db;

    // ASP.NET Core entrega ConexionDb por el constructor (inyeccion de dependencias).
    public CategoriasController(ConexionDb db)
    {
        _db = db;
    }

    [HttpGet]
    public async Task<IActionResult> Listar()
    {
        using var conexion = _db.Crear();
        var categorias = await conexion.QueryAsync<Categoria>(
            "dbo.usp_Categoria_Listar",
            commandType: CommandType.StoredProcedure);
        return Ok(categorias);   // 200 + JSON
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> ObtenerPorId(int id)
    {
        using var conexion = _db.Crear();
        var categoria = await conexion.QueryFirstOrDefaultAsync<Categoria>(
            "dbo.usp_Categoria_ObtenerPorId",
            new { CategoriaId = id },               // parametros del procedimiento
            commandType: CommandType.StoredProcedure);

        if (categoria == null) return NotFound();  // 404
        return Ok(categoria);
    }

    [HttpPost]
    public async Task<IActionResult> Insertar(Categoria categoria)
    {
        using var conexion = _db.Crear();
        // ExecuteScalarAsync lee el primer valor que devuelve el SELECT (el nuevo Id).
        var nuevoId = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Categoria_Insertar",
            new { categoria.Nombre, categoria.Descripcion },
            commandType: CommandType.StoredProcedure);
        return Ok(new { id = nuevoId });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Actualizar(int id, Categoria categoria)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Categoria_Actualizar",
            new { CategoriaId = id, categoria.Nombre, categoria.Descripcion },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();   // 204: todo bien, sin contenido
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Eliminar(int id)
    {
        using var conexion = _db.Crear();
        var filas = await conexion.ExecuteScalarAsync<int>(
            "dbo.usp_Categoria_Eliminar",
            new { CategoriaId = id },
            commandType: CommandType.StoredProcedure);

        if (filas == 0) return NotFound();
        return NoContent();
    }
}
