// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Models/Proveedor.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Modelo de la tabla Proveedor.
// =============================================================================
using System.ComponentModel.DataAnnotations;

namespace InventarioPro.Api.Models;

public class Proveedor
{
    public int ProveedorId { get; set; }

    [Required, MaxLength(150)]
    public string Nombre { get; set; } = "";

    public string? Telefono { get; set; }
    public string? Email { get; set; }
    public string? Direccion { get; set; }
}
