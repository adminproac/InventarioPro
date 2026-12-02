/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/paginas/proveedores/proveedores.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Pagina del CRUD de Proveedores. Mismo patron que Categorias:
 *              cargar lista, guardar (crear/editar), editar, eliminar, cancelar.
 */
import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Observable } from 'rxjs';
import { ProveedorService } from '../../servicios/proveedor.service';
import { Proveedor, mensajeDeError } from '../../modelos';

@Component({
  selector: 'app-proveedores',
  imports: [FormsModule],
  templateUrl: './proveedores.html'
})
export class Proveedores implements OnInit {
  private proveedorService = inject(ProveedorService);

  lista = signal<Proveedor[]>([]);
  mensaje = signal('');
  error = signal('');
  formulario: Proveedor = this.nuevoProveedor();

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.proveedorService.listar().subscribe({
      next: (datos) => this.lista.set(datos),
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  guardar(): void {
    this.limpiarMensajes();
    // Observable<unknown>: insertar devuelve { id } y actualizar no devuelve nada;
    // aqui solo nos importa saber si salio bien o mal.
    const peticion: Observable<unknown> = this.formulario.proveedorId === 0
      ? this.proveedorService.insertar(this.formulario)
      : this.proveedorService.actualizar(this.formulario.proveedorId, this.formulario);

    peticion.subscribe({
      next: () => {
        this.mensaje.set('Proveedor guardado correctamente.');
        this.formulario = this.nuevoProveedor();
        this.cargar();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  editar(proveedor: Proveedor): void {
    this.limpiarMensajes();
    this.formulario = { ...proveedor };
  }

  eliminar(proveedor: Proveedor): void {
    if (!confirm(`¿Eliminar el proveedor "${proveedor.nombre}"?`)) return;
    this.limpiarMensajes();
    this.proveedorService.eliminar(proveedor.proveedorId).subscribe({
      next: () => {
        this.mensaje.set('Proveedor eliminado.');
        this.cargar();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  cancelar(): void {
    this.limpiarMensajes();
    this.formulario = this.nuevoProveedor();
  }

  private nuevoProveedor(): Proveedor {
    return { proveedorId: 0, nombre: '', telefono: '', email: '', direccion: '' };
  }

  private limpiarMensajes(): void {
    this.mensaje.set('');
    this.error.set('');
  }
}
