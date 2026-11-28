package com.acme.web;

@RestController
@RequestMapping("/api/users")
public class UserController {
    @PutMapping("/{id}")
    public User update(@PathVariable Long id, @RequestBody User user) {
        return repository.save(user);
    }

    @PostMapping
    public UserView create(@Valid @RequestBody CreateUserRequest request) {
        return service.create(request);
    }

    @GetMapping
    public Page<User> list(@RequestParam String sort, @RequestParam Sort.Direction dir) {
        Page<User> a = repository.findAll(PageRequest.of(0, 20, Sort.by(dir, sort)));
        Page<User> b = repository.findAll(PageRequest.of(0, 20, Sort.by(Sort.Direction.ASC, "name")));
        return a;
    }

    @PostMapping("/import")
    public String importFrom(@RequestParam String callbackUrl) {
        String body = restTemplate.getForObject(callbackUrl, String.class);
        String fixed = restTemplate.getForObject(PARTNER_URL, String.class);
        return webClient.get().uri("/partners/{id}", 1).retrieve().bodyToMono(String.class).block();
    }

    @InitBinder
    void initBinder(WebDataBinder binder) {
        binder.setDisallowedFields("role");
        binder.setAllowedFields("displayName", "email");
    }
}
