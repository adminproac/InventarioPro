// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Models/Categoria.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Modelo (clase) que representa una fila de la tabla Categoria.
//              Dapper llena estas propiedades automaticamente porque tienen
//              el MISMO nombre que las columnas que devuelve el procedimiento.
// =============================================================================
using System.ComponentModel.DataAnnotations;

namespace InventarioPro.Api.Models;

public class Categoria
{
    public int CategoriaId { get; set; }

    // [Required] hace que la API responda 400 si el nombre viene vacio.
    [Required, MaxLength(100)]
    public string Nombre { get; set; } = "";

    [MaxLength(250)]
    public string? Descripcion { get; set; }   // el "?" significa que puede ser null
}
