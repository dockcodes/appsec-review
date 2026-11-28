package com.acme.api;

@Path("/orders")
@PermitAll
public class OrderResource {
    @GET
    @RolesAllowed("customer")
    public List<Order> list() { return service.mine(); }
}
