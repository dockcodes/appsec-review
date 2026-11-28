func TestInvoiceAuthz(t *testing.T) {
	srv, seed := newTestServer(t)
	for _, tc := range []struct{ name, token string; want int }{{"guest", "", 401}, {"other tenant", tokenFor(seed.UserB), 404}, {"owner", tokenFor(seed.OwnerA), 200}} {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/invoices/"+seed.InvoiceA, nil)
		if tc.token != "" { req.Header.Set("Authorization", "Bearer "+tc.token) }
		rec := httptest.NewRecorder(); srv.ServeHTTP(rec, req)
		if rec.Code != tc.want { t.Errorf("%s: got %d, want %d", tc.name, rec.Code, tc.want) }
	}
}
