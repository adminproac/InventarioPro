/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/paginas/clientes/clientes.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Pagina del CRUD de Clientes. Mismo patron que Categorias.
 *              Si el email ya existe, el procedimiento almacenado responde
 *              un error y aqui se muestra en rojo.
 */
import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Observable } from 'rxjs';
import { ClienteService } from '../../servicios/cliente.service';
import { Cliente, mensajeDeError } from '../../modelos';

@Component({
  selector: 'app-clientes',
  imports: [FormsModule],
  templateUrl: './clientes.html'
})
export class Clientes implements OnInit {
  private clienteService = inject(ClienteService);

  lista = signal<Cliente[]>([]);
  mensaje = signal('');
  error = signal('');
  formulario: Cliente = this.nuevoCliente();

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.clienteService.listar().subscribe({
      next: (datos) => this.lista.set(datos),
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  guardar(): void {
    this.limpiarMensajes();
    // Observable<unknown>: insertar devuelve { id } y actualizar no devuelve nada;
    // aqui solo nos importa saber si salio bien o mal.
    const peticion: Observable<unknown> = this.formulario.clienteId === 0
      ? this.clienteService.insertar(this.formulario)
      : this.clienteService.actualizar(this.formulario.clienteId, this.formulario);

    peticion.subscribe({
      next: () => {
        this.mensaje.set('Cliente guardado correctamente.');
        this.formulario = this.nuevoCliente();
        this.cargar();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  editar(cliente: Cliente): void {
    this.limpiarMensajes();
    this.formulario = { ...cliente };
  }

  eliminar(cliente: Cliente): void {
    if (!confirm(`¿Eliminar al cliente "${cliente.nombres} ${cliente.apellidos}"?`)) return;
    this.limpiarMensajes();
    this.clienteService.eliminar(cliente.clienteId).subscribe({
      next: () => {
        this.mensaje.set('Cliente eliminado.');
        this.cargar();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  cancelar(): void {
    this.limpiarMensajes();
    this.formulario = this.nuevoCliente();
  }

  private nuevoCliente(): Cliente {
    return { clienteId: 0, nombres: '', apellidos: '', email: '', telefono: '', direccion: '' };
  }

  private limpiarMensajes(): void {
    this.mensaje.set('');
    this.error.set('');
  }
}
