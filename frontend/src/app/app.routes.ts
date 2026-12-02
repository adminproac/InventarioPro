/**
 * Proyecto : InventarioPro
 * Archivo  : src/app/app.routes.ts
 * Autor    : Jesus Duarte
 * Fecha    : 2026-12-01
 * Descripcion: Rutas de la aplicacion. Cada URL muestra un componente (pagina).
 *   /               -> Dashboard
 *   /categorias     -> Categorias
 *   /proveedores    -> Proveedores
 *   /productos      -> Productos
 *   /clientes       -> Clientes
 *   /ordenes        -> Ordenes
 */
import { Routes } from '@angular/router';
import { Dashboard } from './paginas/dashboard/dashboard';
import { Categorias } from './paginas/categorias/categorias';
import { Proveedores } from './paginas/proveedores/proveedores';
import { Productos } from './paginas/productos/productos';
import { Clientes } from './paginas/clientes/clientes';
import { Ordenes } from './paginas/ordenes/ordenes';

export const routes: Routes = [
  { path: '', component: Dashboard },
  { path: 'categorias', component: Categorias },
  { path: 'proveedores', component: Proveedores },
  { path: 'productos', component: Productos },
  { path: 'clientes', component: Clientes },
  { path: 'ordenes', component: Ordenes },
  { path: '**', redirectTo: '' }   // cualquier otra URL vuelve al inicio
];
