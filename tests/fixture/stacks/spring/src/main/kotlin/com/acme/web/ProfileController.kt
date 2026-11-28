package com.acme.web

@RestController
class ProfileController(private val repo: UserRepository) {
    @PatchMapping("/api/me")
    fun patch(@RequestBody user: User): User = repo.save(user)

    @PostMapping("/api/me/avatar")
    fun avatar(@RequestBody body: AvatarRequest): String = "ok"

    @GetMapping("/profile/{section}")
    fun section(@PathVariable section: String): String {
        return "profile/$section"
    }
}
