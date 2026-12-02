/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/paginas/categorias/categorias.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Pagina del CRUD de Categorias.
 *   - Al abrir la pagina (ngOnInit) carga la lista desde la API.
 *   - El formulario sirve para CREAR (categoriaId = 0) y para EDITAR (id > 0).
 *   - Usa "signals" de Angular (signal()) para los datos que vienen de la API:
 *     cuando cambian con .set(), Angular vuelve a dibujar la pantalla.
 *   - Este mismo patron se repite en Proveedores, Clientes y Productos.
 */
import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Observable } from 'rxjs';
import { CategoriaService } from '../../servicios/categoria.service';
import { Categoria, mensajeDeError } from '../../modelos';

@Component({
  selector: 'app-categorias',
  imports: [FormsModule],          // FormsModule habilita [(ngModel)] en el HTML
  templateUrl: './categorias.html'
})
export class Categorias implements OnInit {
  private categoriaService = inject(CategoriaService);

  // Datos que se muestran en pantalla
  lista = signal<Categoria[]>([]);
  mensaje = signal('');   // mensaje verde (exito)
  error = signal('');     // mensaje rojo (error)

  // Objeto unido al formulario con [(ngModel)]
  formulario: Categoria = this.nuevaCategoria();

  ngOnInit(): void {
    this.cargar();
  }

  /** Pide la lista a la API y la guarda en la signal "lista". */
  cargar(): void {
    this.categoriaService.listar().subscribe({
      next: (datos) => this.lista.set(datos),
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  /** Crea si el id es 0; si no, actualiza. */
  guardar(): void {
    this.limpiarMensajes();
    // Observable<unknown>: insertar devuelve { id } y actualizar no devuelve nada;
    // aqui solo nos importa saber si salio bien o mal.
    const peticion: Observable<unknown> = this.formulario.categoriaId === 0
      ? this.categoriaService.insertar(this.formulario)
      : this.categoriaService.actualizar(this.formulario.categoriaId, this.formulario);

    peticion.subscribe({
      next: () => {
        this.mensaje.set('Categoría guardada correctamente.');
        this.formulario = this.nuevaCategoria();
        this.cargar();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  /** Copia la fila al formulario. Usamos { ...c } para no editar la fila original. */
  editar(categoria: Categoria): void {
    this.limpiarMensajes();
    this.formulario = { ...categoria };
  }

  eliminar(categoria: Categoria): void {
    if (!confirm(`¿Eliminar la categoría "${categoria.nombre}"?`)) return;
    this.limpiarMensajes();
    this.categoriaService.eliminar(categoria.categoriaId).subscribe({
      next: () => {
        this.mensaje.set('Categoría eliminada.');
        this.cargar();
      },
      error: (e) => this.error.set(mensajeDeError(e))   // ej. "tiene productos asociados"
    });
  }

  cancelar(): void {
    this.limpiarMensajes();
    this.formulario = this.nuevaCategoria();
  }

  private nuevaCategoria(): Categoria {
    return { categoriaId: 0, nombre: '', descripcion: '' };
  }

  private limpiarMensajes(): void {
    this.mensaje.set('');
    this.error.set('');
  }
}
