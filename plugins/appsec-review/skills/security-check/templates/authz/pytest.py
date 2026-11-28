def test_other_tenant_and_role_tampering(db, client, user_factory, invoice_factory, admin_role):
    from rest_framework.test import APIClient
    owner, stranger = user_factory(), user_factory(tenant__name="B")
    api = APIClient(); api.force_authenticate(user=stranger)
    assert api.get(f"/api/invoices/{invoice_factory(tenant=owner.tenant).pk}/").status_code == 404
    client.post("/accounts/register/", {"email": "x@example.test", "password1": "Secret-123!x", "password2": "Secret-123!x", "role": admin_role.pk})
    from django.contrib.auth import get_user_model
    assert get_user_model().objects.get(email="x@example.test").role_id != admin_role.pk
