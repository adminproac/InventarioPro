/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/app.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Componente principal (raiz). Muestra la barra de navegacion y,
 *              debajo, la pagina activa dentro de <router-outlet>.
 *              Es un componente "standalone": no necesita NgModule.
 */
import { Component } from '@angular/core';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';

@Component({
  selector: 'app-root',
  imports: [RouterOutlet, RouterLink, RouterLinkActive],
  templateUrl: './app.html'
})
export class App {
  // Nombre que aparece en la barra superior.
  titulo = 'InventarioPro';
}
