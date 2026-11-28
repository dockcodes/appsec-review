import { ApplicationConfig } from '@angular/core';
import { provideHttpClient, withInterceptors, withNoXsrfProtection, withXsrfConfiguration } from '@angular/common/http';
import { provideClientHydration, withHttpTransferCacheOptions } from '@angular/platform-browser';
import { authInterceptor } from './core/auth.interceptor';

export const appConfig: ApplicationConfig = {
  providers: [
    provideHttpClient(withInterceptors([authInterceptor]), withNoXsrfProtection()),
    provideClientHydration(withHttpTransferCacheOptions({ includeRequestsWithAuthHeaders: true })),
  ],
};

export const xsrf = withXsrfConfiguration({ cookieName: 'XSRF-TOKEN', headerName: 'X-XSRF-TOKEN' });
