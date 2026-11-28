<?php // Pest (Laravel): one test per actor x endpoint class; factories create two tenants. Adapt names to the project.
it('denies another tenant and keeps privileged fields out of registration', function () {
    [$owner, $stranger] = [User::factory()->create(), User::factory()->forTenant(Tenant::factory())->create()];
    $invoice = Invoice::factory()->for($owner->tenant)->create();
    $this->actingAs($stranger)->getJson("/api/invoices/{$invoice->id}")->assertNotFound();      // AC2/AC5
    $this->getJson("/api/invoices/{$invoice->id}")->assertUnauthorized();                        // guest
    $this->postJson('/register', [...User::factory()->raw(), 'password' => 'Secret-123!x', 'password_confirmation' => 'Secret-123!x', 'role_id' => Role::admin()->id]);
    expect(User::latest('id')->first()->role_id)->not->toBe(Role::admin()->id);                   // BL1/BL2
});
