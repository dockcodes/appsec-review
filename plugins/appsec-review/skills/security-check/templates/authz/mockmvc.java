@Test void otherTenantAndLowestRoleAreDenied() throws Exception {
    long invoiceOfTenantA = fixtures.invoiceFor("tenant-a");
    mvc.perform(get("/api/invoices/{id}", invoiceOfTenantA)).andExpect(status().isUnauthorized());
    mvc.perform(get("/api/invoices/{id}", invoiceOfTenantA).with(user("bob@tenant-b").roles("USER"))).andExpect(status().isNotFound());
    mvc.perform(delete("/api/invoices/{id}", invoiceOfTenantA).with(user("viewer@tenant-a").roles("VIEWER")).with(csrf())).andExpect(status().isForbidden());
    mvc.perform(post("/api/register").contentType("application/json").content("{\"email\":\"x@example.test\",\"password\":\"Secret-123!x\",\"role\":\"ADMIN\"}").with(csrf()));
    assertThat(users.findByEmail("x@example.test").map(User::getRole)).isNotEqualTo(Optional.of(Role.ADMIN));
}
