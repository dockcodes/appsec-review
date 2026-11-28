import { Routes } from '@angular/router';
import { adminGuard } from './core/admin.guard';

export const routes: Routes = [
  { path: 'admin', canActivate: [adminGuard], loadComponent: () => import('./admin/admin.component').then((m) => m.AdminComponent) },
  { path: '', loadComponent: () => import('./home/home.component').then((m) => m.HomeComponent) },
];
