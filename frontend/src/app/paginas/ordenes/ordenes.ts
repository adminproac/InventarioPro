/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/paginas/ordenes/ordenes.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Pagina de Ordenes. Tiene 3 partes:
 *   1. "Nueva orden": se elige el cliente y se agregan productos a un
 *      "carrito" local (la lista "lineas"). Nada se guarda hasta pulsar
 *      "Crear orden"; ahi se envia TODO en una sola peticion.
 *   2. Lista de ordenes: ver detalle, cambiar estado, eliminar.
 *   3. Detalle de la orden seleccionada: sus lineas (se puede quitar una).
 * El backend valida el stock y calcula precios/totales (no confiamos en el
 * navegador para eso; el total de aqui es solo una vista previa).
 */
import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { CurrencyPipe, DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { OrdenService } from '../../servicios/orden.service';
import { ClienteService } from '../../servicios/cliente.service';
import { ProductoService } from '../../servicios/producto.service';
import { Cliente, Orden, OrdenDetalle, Producto, mensajeDeError } from '../../modelos';

/** Una linea del "carrito" antes de crear la orden. */
interface LineaCarrito {
  productoId: number;
  nombre: string;
  precio: number;
  cantidad: number;
}

@Component({
  selector: 'app-ordenes',
  imports: [FormsModule, CurrencyPipe, DatePipe],
  templateUrl: './ordenes.html'
})
export class Ordenes implements OnInit {
  private ordenService = inject(OrdenService);
  private clienteService = inject(ClienteService);
  private productoService = inject(ProductoService);

  // Listas que vienen de la API
  ordenes = signal<Orden[]>([]);
  clientes = signal<Cliente[]>([]);
  productos = signal<Producto[]>([]);

  // Orden que el usuario esta viendo en detalle (null = ninguna)
  ordenSeleccionada = signal<Orden | null>(null);

  mensaje = signal('');
  error = signal('');

  // Estados permitidos (los mismos del CHECK en la tabla Orden)
  estados = ['Pendiente', 'Pagada', 'Cancelada'];

  // ----- Datos del formulario "Nueva orden" -----
  clienteId = 0;
  productoId = 0;
  cantidad = 1;
  lineas = signal<LineaCarrito[]>([]);

  // computed(): se recalcula solo cada vez que cambia "lineas".
  totalCarrito = computed(() =>
    this.lineas().reduce((suma, l) => suma + l.precio * l.cantidad, 0)
  );

  ngOnInit(): void {
    this.cargarOrdenes();
    this.cargarProductos();
    this.clienteService.listar().subscribe((datos) => this.clientes.set(datos));
  }

  cargarOrdenes(): void {
    this.ordenService.listar().subscribe({
      next: (datos) => this.ordenes.set(datos),
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  /** Los productos se recargan despues de crear/eliminar para ver el stock nuevo. */
  cargarProductos(): void {
    this.productoService.listar().subscribe((datos) => this.productos.set(datos));
  }

  // ======================= 1. Nueva orden =======================

  agregarLinea(): void {
    this.limpiarMensajes();
    const producto = this.productos().find((p) => p.productoId === this.productoId);
    if (!producto || this.cantidad < 1) {
      this.error.set('Seleccione un producto y una cantidad mayor que 0.');
      return;
    }

    // Si el producto ya esta en el carrito, sumamos la cantidad.
    const existente = this.lineas().find((l) => l.productoId === producto.productoId);
    const cantidadTotal = (existente?.cantidad ?? 0) + this.cantidad;
    if (cantidadTotal > producto.stock) {
      this.error.set(`Solo hay ${producto.stock} unidades de "${producto.nombre}".`);
      return;
    }

    if (existente) {
      // map() crea una lista NUEVA (las signals detectan cambios por referencia).
      this.lineas.set(this.lineas().map((l) =>
        l.productoId === producto.productoId ? { ...l, cantidad: cantidadTotal } : l));
    } else {
      this.lineas.set([...this.lineas(), {
        productoId: producto.productoId,
        nombre: producto.nombre,
        precio: producto.precio,
        cantidad: this.cantidad
      }]);
    }

    this.productoId = 0;
    this.cantidad = 1;
  }

  quitarLinea(indice: number): void {
    this.lineas.set(this.lineas().filter((_, i) => i !== indice));
  }

  crearOrden(): void {
    this.limpiarMensajes();
    if (this.clienteId === 0 || this.lineas().length === 0) {
      this.error.set('Seleccione un cliente y agregue al menos un producto.');
      return;
    }

    // Solo enviamos lo necesario: el precio lo pone SQL Server.
    const orden = {
      clienteId: this.clienteId,
      detalles: this.lineas().map((l) => ({ productoId: l.productoId, cantidad: l.cantidad }))
    };

    this.ordenService.crear(orden).subscribe({
      next: (respuesta) => {
        this.mensaje.set(`Orden #${respuesta.id} creada correctamente.`);
        this.clienteId = 0;
        this.lineas.set([]);
        this.cargarOrdenes();
        this.cargarProductos();
      },
      error: (e) => this.error.set(mensajeDeError(e))   // ej. "Stock insuficiente"
    });
  }

  // ======================= 2. Lista de ordenes =======================

  verDetalle(orden: Orden): void {
    this.ordenService.obtenerPorId(orden.ordenId).subscribe({
      next: (datos) => this.ordenSeleccionada.set(datos),
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  cambiarEstado(orden: Orden, estado: string): void {
    this.limpiarMensajes();
    this.ordenService.cambiarEstado(orden.ordenId, estado).subscribe({
      next: () => {
        this.mensaje.set(`Orden #${orden.ordenId} ahora está "${estado}".`);
        this.cargarOrdenes();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  eliminar(orden: Orden): void {
    if (!confirm(`¿Eliminar la orden #${orden.ordenId}? El stock se devolverá al inventario.`)) return;
    this.limpiarMensajes();
    this.ordenService.eliminar(orden.ordenId).subscribe({
      next: () => {
        this.mensaje.set('Orden eliminada.');
        if (this.ordenSeleccionada()?.ordenId === orden.ordenId) this.ordenSeleccionada.set(null);
        this.cargarOrdenes();
        this.cargarProductos();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  // ======================= 3. Detalle =======================

  eliminarDetalle(detalle: OrdenDetalle): void {
    if (!confirm(`¿Quitar "${detalle.productoNombre}" de la orden?`)) return;
    this.ordenService.eliminarDetalle(detalle.ordenDetalleId).subscribe({
      next: () => {
        // Volvemos a pedir la orden para ver el total nuevo.
        const orden = this.ordenSeleccionada();
        if (orden) this.verDetalle(orden);
        this.cargarOrdenes();
        this.cargarProductos();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  private limpiarMensajes(): void {
    this.mensaje.set('');
    this.error.set('');
  }
}
