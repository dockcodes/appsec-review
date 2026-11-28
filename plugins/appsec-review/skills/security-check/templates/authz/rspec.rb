RSpec.describe "Invoices authz", type: :request do
  let(:invoice) { create(:invoice) }
  it("hides other tenants") { sign_in create(:user, tenant: create(:tenant)); get "/invoices/#{invoice.id}"; expect(response).to have_http_status(:not_found) }
  it("blocks the lowest role") { sign_in create(:user, :viewer, tenant: invoice.tenant); delete "/invoices/#{invoice.id}"; expect(response).to have_http_status(:forbidden) }
  it("ignores role at signup") do
    post "/users", params: { user: { email: "x@example.test", password: "Secret-123!x", role: "admin", admin: true } }
    expect(User.find_by(email: "x@example.test")&.admin?).to be_falsey
  end
end
