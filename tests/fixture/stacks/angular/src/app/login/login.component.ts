import { Component, inject } from '@angular/core';
import { ActivatedRoute, Router } from '@angular/router';

@Component({ selector: 'app-login', templateUrl: './login.component.html' })
export class LoginComponent {
  private router = inject(Router);
  private route = inject(ActivatedRoute);

  onLoggedIn() {
    this.router.navigateByUrl(this.route.snapshot.queryParamMap.get('returnUrl') || '/');
  }

  onSearch(q: string) {
    this.router.navigate(['/search'], { queryParams: { q } });
  }
}
