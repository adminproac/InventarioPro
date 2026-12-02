// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Models/Resumen.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Numeros que muestra el Dashboard (usp_Dashboard_Resumen).
// =============================================================================
namespace InventarioPro.Api.Models;

public class Resumen
{
    public int TotalCategorias { get; set; }
    public int TotalProveedores { get; set; }
    public int TotalProductos { get; set; }
    public int TotalClientes { get; set; }
    public int TotalOrdenes { get; set; }
    public decimal VentasTotales { get; set; }
    public int ProductosBajoStock { get; set; }
}
