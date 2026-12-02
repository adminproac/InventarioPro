/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/servicios/producto.service.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Servicio que habla con la API de productos (/api/productos).
 *              Los componentes NUNCA llaman a HttpClient directamente: usan
 *              este servicio. Asi, si cambia la URL, solo se cambia aqui.
 *              Cada metodo devuelve un Observable: la peticion HTTP se hace
 *              cuando el componente llama a .subscribe().
 */
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Producto, RespuestaId } from '../modelos';

// providedIn: 'root' = una sola instancia para toda la aplicacion.
@Injectable({ providedIn: 'root' })
export class ProductoService {
  private http = inject(HttpClient);

  // URL relativa: nginx (o el proxy de "ng serve") la envia al backend.
  private url = '/api/productos';

  /** GET /api/productos -> lista completa */
  listar(): Observable<Producto[]> {
    return this.http.get<Producto[]>(this.url);
  }

  /** GET /api/productos/{id} -> un registro */
  obtenerPorId(id: number): Observable<Producto> {
    return this.http.get<Producto>(`${this.url}/${id}`);
  }

  /** POST /api/productos -> crea y devuelve { id } */
  insertar(dato: Producto): Observable<RespuestaId> {
    return this.http.post<RespuestaId>(this.url, dato);
  }

  /** PUT /api/productos/{id} -> actualiza */
  actualizar(id: number, dato: Producto): Observable<void> {
    return this.http.put<void>(`${this.url}/${id}`, dato);
  }

  /** DELETE /api/productos/{id} -> elimina */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/${id}`);
  }

  /**
   * POST /api/productos/{id}/imagen -> sube una foto.
   * Se usa FormData porque es un archivo (multipart/form-data), no JSON.
   * El nombre "archivo" debe ser igual al parametro del controlador en C#.
   */
  subirImagen(id: number, archivo: File): Observable<{ imagenUrl: string }> {
    const formulario = new FormData();
    formulario.append('archivo', archivo);
    return this.http.post<{ imagenUrl: string }>(`${this.url}/${id}/imagen`, formulario);
  }
}
