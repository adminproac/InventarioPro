/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/servicios/categoria.service.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Servicio que habla con la API de categorias (/api/categorias).
 *              Los componentes NUNCA llaman a HttpClient directamente: usan
 *              este servicio. Asi, si cambia la URL, solo se cambia aqui.
 *              Cada metodo devuelve un Observable: la peticion HTTP se hace
 *              cuando el componente llama a .subscribe().
 */
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Categoria, RespuestaId } from '../modelos';

// providedIn: 'root' = una sola instancia para toda la aplicacion.
@Injectable({ providedIn: 'root' })
export class CategoriaService {
  private http = inject(HttpClient);

  // URL relativa: nginx (o el proxy de "ng serve") la envia al backend.
  private url = '/api/categorias';

  /** GET /api/categorias -> lista completa */
  listar(): Observable<Categoria[]> {
    return this.http.get<Categoria[]>(this.url);
  }

  /** GET /api/categorias/{id} -> un registro */
  obtenerPorId(id: number): Observable<Categoria> {
    return this.http.get<Categoria>(`${this.url}/${id}`);
  }

  /** POST /api/categorias -> crea y devuelve { id } */
  insertar(dato: Categoria): Observable<RespuestaId> {
    return this.http.post<RespuestaId>(this.url, dato);
  }

  /** PUT /api/categorias/{id} -> actualiza */
  actualizar(id: number, dato: Categoria): Observable<void> {
    return this.http.put<void>(`${this.url}/${id}`, dato);
  }

  /** DELETE /api/categorias/{id} -> elimina */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/${id}`);
  }
}
