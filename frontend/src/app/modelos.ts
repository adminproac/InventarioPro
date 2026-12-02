/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/modelos.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Interfaces de TypeScript que describen los datos que envia y
 *              recibe la API. Son el "contrato" entre frontend y backend.
 *              Los nombres van en camelCase porque ASP.NET Core convierte
 *              "CategoriaId" (C#) en "categoriaId" (JSON).
 *              El signo "?" significa que el campo es opcional.
 */

export interface Categoria {
  categoriaId: number;
  nombre: string;
  descripcion?: string;
}

export interface Proveedor {
  proveedorId: number;
  nombre: string;
  telefono?: string;
  email?: string;
  direccion?: string;
}

export interface Producto {
  productoId: number;
  nombre: string;
  descripcion?: string;
  precio: number;
  stock: number;
  imagenUrl?: string;
  categoriaId: number;
  proveedorId: number;
  categoriaNombre?: string;   // solo lectura (viene del JOIN)
  proveedorNombre?: string;   // solo lectura (viene del JOIN)
}

export interface Cliente {
  clienteId: number;
  nombres: string;
  apellidos: string;
  email: string;
  telefono?: string;
  direccion?: string;
}

export interface OrdenDetalle {
  ordenDetalleId: number;
  ordenId: number;
  productoId: number;
  productoNombre?: string;
  cantidad: number;
  precioUnitario: number;
  subtotal: number;
}

export interface Orden {
  ordenId: number;
  clienteId: number;
  clienteNombre?: string;
  fecha: string;
  estado: string;
  total: number;
  detalles: OrdenDetalle[];
}

/** Lo que el frontend envia para crear una orden nueva. */
export interface OrdenCrear {
  clienteId: number;
  detalles: { productoId: number; cantidad: number }[];
}

/** Numeros del Dashboard. */
export interface Resumen {
  totalCategorias: number;
  totalProveedores: number;
  totalProductos: number;
  totalClientes: number;
  totalOrdenes: number;
  ventasTotales: number;
  productosBajoStock: number;
}

/** Respuesta de la API cuando se crea un registro: { id: 5 } */
export interface RespuestaId {
  id: number;
}

/**
 * Saca el mensaje de error que envia la API ({ mensaje: '...' }) o un texto
 * generico si no hay. La usan todas las paginas.
 */
export function mensajeDeError(error: any): string {
  return error?.error?.mensaje ?? error?.error?.title ?? 'Ocurrió un error. Revise que la API esté funcionando.';
}
