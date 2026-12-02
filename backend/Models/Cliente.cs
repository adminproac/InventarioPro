// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Models/Cliente.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Modelo de la tabla Cliente.
// =============================================================================
using System.ComponentModel.DataAnnotations;

namespace InventarioPro.Api.Models;

public class Cliente
{
    public int ClienteId { get; set; }

    [Required, MaxLength(100)]
    public string Nombres { get; set; } = "";

    [Required, MaxLength(100)]
    public string Apellidos { get; set; } = "";

    [Required, EmailAddress]
    public string Email { get; set; } = "";

    public string? Telefono { get; set; }
    public string? Direccion { get; set; }
}
