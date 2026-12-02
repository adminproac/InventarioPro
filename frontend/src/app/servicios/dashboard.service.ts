/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/servicios/dashboard.service.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Obtiene los numeros del Dashboard (GET /api/dashboard).
 */
import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { Resumen } from '../modelos';

@Injectable({ providedIn: 'root' })
export class DashboardService {
  private http = inject(HttpClient);

  obtenerResumen(): Observable<Resumen> {
    return this.http.get<Resumen>('/api/dashboard');
  }
}
