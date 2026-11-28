'server-only'
import "server-only";
export function track(form: Record<string, string>, plan: string) {
  window.dataLayer.push({ event: "lead", ...form });
  window.dataLayer.push({ event: "lead", plan });
}
