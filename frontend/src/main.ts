/**
 * Proyecto : InventarioPro
 * Archivo  : src/main.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Punto de entrada del frontend. Arranca el componente principal
 *              (App) con la configuracion de app.config.ts.
 */
import { bootstrapApplication } from '@angular/platform-browser';
import { appConfig } from './app/app.config';
import { App } from './app/app';

bootstrapApplication(App, appConfig)
  .catch((err) => console.error(err));
