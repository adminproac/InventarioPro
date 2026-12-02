// =============================================================================
// Proyecto : InventarioPro
// Archivo  : Models/Orden.cs
// Autor    : Jesus Duarte
// Fecha    : 2026-12-01
// Descripcion: Modelos para las ordenes:
//   - Orden          : encabezado (tabla Orden).
//   - OrdenDetalle   : una linea del pedido (tabla OrdenDetalle).
//   - OrdenCrear     : lo que envia el frontend para crear una orden completa.
//   - LineaOrden     : una linea dentro de OrdenCrear.
//   - CambioEstado   : cuerpo para cambiar el estado de una orden.
//   - CambioCantidad : cuerpo para cambiar la cantidad de una linea.
// =============================================================================
using System.ComponentModel.DataAnnotations;

namespace InventarioPro.Api.Models;

public class Orden
{
    public int OrdenId { get; set; }
    public int ClienteId { get; set; }
    public string? ClienteNombre { get; set; }   // viene del JOIN con Cliente
    public DateTime Fecha { get; set; }
    public string Estado { get; set; } = "Pendiente";
    public decimal Total { get; set; }

    // Lineas de la orden (se llenan solo en GET /api/ordenes/{id})
    public List<OrdenDetalle> Detalles { get; set; } = new();
}

public class OrdenDetalle
{
    public int OrdenDetalleId { get; set; }
    public int OrdenId { get; set; }
    public int ProductoId { get; set; }
    public string? ProductoNombre { get; set; }   // viene del JOIN con Producto
    public int Cantidad { get; set; }
    public decimal PrecioUnitario { get; set; }
    public decimal Subtotal { get; set; }
}

public class OrdenCrear
{
    [Range(1, int.MaxValue, ErrorMessage = "Seleccione un cliente.")]
    public int ClienteId { get; set; }

    [MinLength(1, ErrorMessage = "La orden debe tener al menos un producto.")]
    public List<LineaOrden> Detalles { get; set; } = new();
}

public class LineaOrden
{
    public int ProductoId { get; set; }

    [Range(1, int.MaxValue)]
    public int Cantidad { get; set; }
}

public class CambioEstado
{
    [Required]
    public string Estado { get; set; } = "";
}

public class CambioCantidad
{
    [Range(1, int.MaxValue)]
    public int Cantidad { get; set; }
}
