import { Injectable, inject } from '@angular/core';
import { JwtHelperService } from '@auth0/angular-jwt';

@Injectable({ providedIn: 'root' })
export class AuthService {
  private jwtHelper = inject(JwtHelperService);
  private openAiKey = import.meta.env.NG_APP_OPENAI_API_KEY;
  private apiUrl = import.meta.env.NG_APP_API_URL;

  onLogin(res: { token: string }) {
    localStorage.setItem('access_token', res.token);
  }

  permissions(token: string): string[] {
    return this.jwtHelper.decodeToken(token).permissions;
  }

  expired(token: string): boolean {
    return this.jwtHelper.isTokenExpired(token);
  }
}
