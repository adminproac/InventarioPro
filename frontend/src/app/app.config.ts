/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/app.config.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Configuracion global de Angular (los "providers").
 *   - provideRouter    : activa la navegacion entre paginas (app.routes.ts).
 *   - provideHttpClient: permite que los servicios llamen a la API con HttpClient.
 */
import { ApplicationConfig, provideBrowserGlobalErrorListeners } from '@angular/core';
import { provideRouter } from '@angular/router';
import { provideHttpClient } from '@angular/common/http';
import { routes } from './app.routes';

export const appConfig: ApplicationConfig = {
  providers: [
    provideBrowserGlobalErrorListeners(),
    provideRouter(routes),
    provideHttpClient()
  ]
};
