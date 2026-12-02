/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/paginas/dashboard/dashboard.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Pantalla de inicio. Muestra totales (categorias, productos,
 *              clientes, ordenes, ventas) que calcula usp_Dashboard_Resumen.
 */
import { Component, OnInit, inject, signal } from '@angular/core';
import { CurrencyPipe } from '@angular/common';
import { RouterLink } from '@angular/router';
import { DashboardService } from '../../servicios/dashboard.service';
import { Resumen, mensajeDeError } from '../../modelos';

@Component({
  selector: 'app-dashboard',
  imports: [CurrencyPipe, RouterLink],
  templateUrl: './dashboard.html'
})
export class Dashboard implements OnInit {
  private dashboardService = inject(DashboardService);

  // null mientras llega la respuesta de la API
  resumen = signal<Resumen | null>(null);
  error = signal('');

  ngOnInit(): void {
    this.dashboardService.obtenerResumen().subscribe({
      next: (datos) => this.resumen.set(datos),
      error: (e) => this.error.set(mensajeDeError(e))
    });
  }
}
