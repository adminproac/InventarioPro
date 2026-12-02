/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/servicios/cliente.service.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Servicio que habla con la API de clientes (/api/clientes).
 *              Los componentes NUNCA llaman a HttpClient directamente: usan
 *              este servicio. Asi, si cambia la URL, solo se cambia aqui.
 *              Cada metodo devuelve un Observable: la peticion HTTP se hace
 *              cuando el componente llama a .subscribe().
 */
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Cliente, RespuestaId } from '../modelos';

// providedIn: 'root' = una sola instancia para toda la aplicacion.
@Injectable({ providedIn: 'root' })
export class ClienteService {
  private http = inject(HttpClient);

  // URL relativa: nginx (o el proxy de "ng serve") la envia al backend.
  private url = '/api/clientes';

  /** GET /api/clientes -> lista completa */
  listar(): Observable<Cliente[]> {
    return this.http.get<Cliente[]>(this.url);
  }

  /** GET /api/clientes/{id} -> un registro */
  obtenerPorId(id: number): Observable<Cliente> {
    return this.http.get<Cliente>(`${this.url}/${id}`);
  }

  /** POST /api/clientes -> crea y devuelve { id } */
  insertar(dato: Cliente): Observable<RespuestaId> {
    return this.http.post<RespuestaId>(this.url, dato);
  }

  /** PUT /api/clientes/{id} -> actualiza */
  actualizar(id: number, dato: Cliente): Observable<void> {
    return this.http.put<void>(`${this.url}/${id}`, dato);
  }

  /** DELETE /api/clientes/{id} -> elimina */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/${id}`);
  }
}
