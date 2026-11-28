package com.acme.web;

@Controller
@CrossOrigin
public class AccountPageController {
    @PostMapping("/account")
    public String save(@ModelAttribute("account") Account account, @RequestParam String next) {
        repository.save(account);
        return "redirect:" + next;
    }

    @GetMapping("/account/{tab}")
    @PreAuthorize("hasRole('USER')")
    public String tab(@PathVariable String tab, @ModelAttribute AccountForm form) {
        if (tab.isEmpty()) return "redirect:/account/" + DEFAULT_TAB;
        return "account/" + tab;
    }

    @GetMapping("/home")
    public String home() { return "home"; }

    @GetMapping("/partner")
    @CrossOrigin(origins = "https://partner.acme.com")
    public String partner() { return "partner"; }
}
