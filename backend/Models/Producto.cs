// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Models/Producto.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Modelo de la tabla Producto. Incluye CategoriaNombre y
//              ProveedorNombre, que vienen del JOIN en usp_Producto_Listar
//              (son solo de lectura, no se guardan en la tabla Producto).
// =============================================================================
using System.ComponentModel.DataAnnotations;

namespace InventarioPro.Api.Models;

public class Producto
{
    public int ProductoId { get; set; }

    [Required, MaxLength(150)]
    public string Nombre { get; set; } = "";

    public string? Descripcion { get; set; }

    [Range(0, 9999999)]
    public decimal Precio { get; set; }

    [Range(0, int.MaxValue)]
    public int Stock { get; set; }

    public string? ImagenUrl { get; set; }

    // Llaves foraneas
    public int CategoriaId { get; set; }
    public int ProveedorId { get; set; }

    // Datos extra que llegan del JOIN (solo para mostrar en pantalla)
    public string? CategoriaNombre { get; set; }
    public string? ProveedorNombre { get; set; }
}
