/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/servicios/proveedor.service.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Servicio que habla con la API de proveedores (/api/proveedores).
 *              Los componentes NUNCA llaman a HttpClient directamente: usan
 *              este servicio. Asi, si cambia la URL, solo se cambia aqui.
 *              Cada metodo devuelve un Observable: la peticion HTTP se hace
 *              cuando el componente llama a .subscribe().
 */
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Proveedor, RespuestaId } from '../modelos';

// providedIn: 'root' = una sola instancia para toda la aplicacion.
@Injectable({ providedIn: 'root' })
export class ProveedorService {
  private http = inject(HttpClient);

  // URL relativa: nginx (o el proxy de "ng serve") la envia al backend.
  private url = '/api/proveedores';

  /** GET /api/proveedores -> lista completa */
  listar(): Observable<Proveedor[]> {
    return this.http.get<Proveedor[]>(this.url);
  }

  /** GET /api/proveedores/{id} -> un registro */
  obtenerPorId(id: number): Observable<Proveedor> {
    return this.http.get<Proveedor>(`${this.url}/${id}`);
  }

  /** POST /api/proveedores -> crea y devuelve { id } */
  insertar(dato: Proveedor): Observable<RespuestaId> {
    return this.http.post<RespuestaId>(this.url, dato);
  }

  /** PUT /api/proveedores/{id} -> actualiza */
  actualizar(id: number, dato: Proveedor): Observable<void> {
    return this.http.put<void>(`${this.url}/${id}`, dato);
  }

  /** DELETE /api/proveedores/{id} -> elimina */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/${id}`);
  }
}
