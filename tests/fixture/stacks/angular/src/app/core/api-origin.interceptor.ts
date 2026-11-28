import { HttpInterceptorFn } from '@angular/common/http';
import { environment } from '../../environments/environment';

export const apiOriginInterceptor: HttpInterceptorFn = (req, next) => {
  if (!req.url.startsWith(environment.apiUrl)) return next(req);
  const headers = req.url.startsWith(environment.apiUrl) ? { Authorization: `Bearer ${sessionToken()}` } : {};
  return next(req.clone({ setHeaders: headers }));
};
