/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/paginas/productos/productos.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Pagina del CRUD de Productos con subida de imagen.
 *   - Carga 3 listas: productos, categorias y proveedores (para los <select>).
 *   - Al guardar: 1) crea o actualiza el producto y 2) si el usuario eligio
 *     una imagen, la sube a S3 (LocalStack) con el Id del producto.
 */
import { Component, ElementRef, OnInit, ViewChild, inject, signal } from '@angular/core';
import { CurrencyPipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ProductoService } from '../../servicios/producto.service';
import { CategoriaService } from '../../servicios/categoria.service';
import { ProveedorService } from '../../servicios/proveedor.service';
import { Categoria, Producto, Proveedor, mensajeDeError } from '../../modelos';

@Component({
  selector: 'app-productos',
  imports: [FormsModule, CurrencyPipe],   // CurrencyPipe = formato de moneda ($)
  templateUrl: './productos.html'
})
export class Productos implements OnInit {
  private productoService = inject(ProductoService);
  private categoriaService = inject(CategoriaService);
  private proveedorService = inject(ProveedorService);

  lista = signal<Producto[]>([]);
  categorias = signal<Categoria[]>([]);
  proveedores = signal<Proveedor[]>([]);
  mensaje = signal('');
  error = signal('');

  formulario: Producto = this.nuevoProducto();

  // Archivo de imagen elegido en el <input type="file"> (o null si no hay).
  archivo: File | null = null;

  // Referencia al <input type="file"> para poder limpiarlo despues de guardar.
  @ViewChild('inputArchivo') inputArchivo?: ElementRef<HTMLInputElement>;

  ngOnInit(): void {
    this.cargar();
    this.categoriaService.listar().subscribe((datos) => this.categorias.set(datos));
    this.proveedorService.listar().subscribe((datos) => this.proveedores.set(datos));
  }

  cargar(): void {
    this.productoService.listar().subscribe({
      next: (datos) => this.lista.set(datos),
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  /** Se ejecuta cuando el usuario elige un archivo. */
  seleccionarArchivo(evento: Event): void {
    const input = evento.target as HTMLInputElement;
    this.archivo = input.files && input.files.length > 0 ? input.files[0] : null;
  }

  guardar(): void {
    this.limpiarMensajes();

    // Validacion simple antes de llamar a la API.
    if (this.formulario.categoriaId === 0 || this.formulario.proveedorId === 0) {
      this.error.set('Seleccione una categoría y un proveedor.');
      return;
    }

    if (this.formulario.productoId === 0) {
      // CREAR: la API devuelve { id } del producto nuevo.
      this.productoService.insertar(this.formulario).subscribe({
        next: (respuesta) => this.subirImagenSiHay(respuesta.id),
        error: (e) => this.error.set(mensajeDeError(e))
      });
    } else {
      // EDITAR: ya conocemos el id.
      const id = this.formulario.productoId;
      this.productoService.actualizar(id, this.formulario).subscribe({
        next: () => this.subirImagenSiHay(id),
        error: (e) => this.error.set(mensajeDeError(e))
      });
    }
  }

  /** Paso 2 de guardar: sube la imagen (si se eligio una) y termina. */
  private subirImagenSiHay(productoId: number): void {
    if (!this.archivo) {
      this.terminarGuardado('Producto guardado correctamente.');
      return;
    }
    this.productoService.subirImagen(productoId, this.archivo).subscribe({
      next: () => this.terminarGuardado('Producto e imagen guardados correctamente.'),
      error: (e) => {
        this.terminarGuardado('Producto guardado, pero la imagen no se pudo subir.');
        this.error.set(mensajeDeError(e));
      }
    });
  }

  private terminarGuardado(texto: string): void {
    this.mensaje.set(texto);
    this.formulario = this.nuevoProducto();
    this.archivo = null;
    if (this.inputArchivo) this.inputArchivo.nativeElement.value = '';
    this.cargar();
  }

  editar(producto: Producto): void {
    this.limpiarMensajes();
    this.formulario = { ...producto };
  }

  eliminar(producto: Producto): void {
    if (!confirm(`¿Eliminar el producto "${producto.nombre}"?`)) return;
    this.limpiarMensajes();
    this.productoService.eliminar(producto.productoId).subscribe({
      next: () => {
        this.mensaje.set('Producto eliminado.');
        this.cargar();
      },
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }

  cancelar(): void {
    this.limpiarMensajes();
    this.formulario = this.nuevoProducto();
    this.archivo = null;
    if (this.inputArchivo) this.inputArchivo.nativeElement.value = '';
  }

  private nuevoProducto(): Producto {
    return { productoId: 0, nombre: '', descripcion: '', precio: 0, stock: 0, categoriaId: 0, proveedorId: 0 };
  }

  private limpiarMensajes(): void {
    this.mensaje.set('');
    this.error.set('');
  }
}
