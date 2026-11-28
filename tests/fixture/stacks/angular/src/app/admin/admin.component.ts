import { Component, ElementRef, Renderer2, inject } from '@angular/core';
import { DomSanitizer, SafeHtml, SafeResourceUrl } from '@angular/platform-browser';
import { FormBuilder } from '@angular/forms';

@Component({ selector: 'app-admin', templateUrl: './admin.component.html' })
export class AdminComponent {
  private sanitizer = inject(DomSanitizer);
  private renderer = inject(Renderer2);
  private host = inject(ElementRef);
  private fb = inject(FormBuilder);

  form = this.fb.group({
    email: [{ value: '', disabled: true }],
    role: [{ value: 'viewer', disabled: true }],
    tenantId: [''],
  });

  render(page: Page, note: Note): { body: SafeHtml; video: SafeResourceUrl } {
    this.renderer.setProperty(this.host.nativeElement, 'innerHTML', note.html);
    this.renderer.setProperty(this.host.nativeElement, 'textContent', note.title);
    return {
      body: this.sanitizer.bypassSecurityTrustHtml(page.body),
      video: this.sanitizer.bypassSecurityTrustResourceUrl('https://www.youtube-nocookie.com/embed/intro'),
    };
  }
}
