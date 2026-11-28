package com.acme.web;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/accounts")
public class AccountController {

    @GetMapping("/{id}")
    public Account get(@PathVariable Long id) {
        return null;
    }

    @PreAuthorize("hasRole('ADMIN')")
    @PostMapping
    public Account create(@RequestBody Account a) {
        return a;
    }

    @RequestMapping(value = "/{id}/close", method = RequestMethod.PUT)
    public void close(@PathVariable Long id) {
    }
}
