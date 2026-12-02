/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/servicios/orden.service.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Servicio para Ordenes y sus lineas (OrdenDetalle).
 *              Una orden se crea en UNA sola peticion con todas sus lineas;
 *              el backend la guarda dentro de una transaccion.
 */
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Orden, OrdenCrear, OrdenDetalle, RespuestaId } from '../modelos';

@Injectable({ providedIn: 'root' })
export class OrdenService {
  private http = inject(HttpClient);
  private url = '/api/ordenes';

  /** GET /api/ordenes -> lista de ordenes (sin lineas) */
  listar(): Observable<Orden[]> {
    return this.http.get<Orden[]>(this.url);
  }

  /** GET /api/ordenes/{id} -> una orden CON sus lineas */
  obtenerPorId(id: number): Observable<Orden> {
    return this.http.get<Orden>(`${this.url}/${id}`);
  }

  /** POST /api/ordenes -> crea la orden con todas sus lineas */
  crear(orden: OrdenCrear): Observable<RespuestaId> {
    return this.http.post<RespuestaId>(this.url, orden);
  }

  /** PUT /api/ordenes/{id}/estado -> Pendiente, Pagada o Cancelada */
  cambiarEstado(id: number, estado: string): Observable<void> {
    return this.http.put<void>(`${this.url}/${id}/estado`, { estado });
  }

  /** DELETE /api/ordenes/{id} -> elimina (el stock se devuelve en SQL) */
  eliminar(id: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/${id}`);
  }

  /** DELETE /api/ordenes/detalles/{detalleId} -> quita una linea */
  eliminarDetalle(detalleId: number): Observable<void> {
    return this.http.delete<void>(`${this.url}/detalles/${detalleId}`);
  }

  /** GET /api/ordenes/{id}/detalles -> solo las lineas */
  listarDetalles(id: number): Observable<OrdenDetalle[]> {
    return this.http.get<OrdenDetalle[]>(`${this.url}/${id}/detalles`);
  }
}
