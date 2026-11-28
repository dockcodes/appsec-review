package com.acme.config;

@Configuration
@EnableWebSecurity
public class SecurityConfig {
    @Bean
    SecurityFilterChain chain(HttpSecurity http) throws Exception {
        http
            .csrf(AbstractHttpConfigurer::disable)
            .authorizeHttpRequests(auth -> auth
                .requestMatchers("/login", "/css/**").permitAll()
                .requestMatchers("/actuator/**").permitAll()
                .anyRequest().authenticated())
            .sessionManagement(s -> s.sessionFixation(f -> f.none()))
            .rememberMe(r -> r.key("acme-remember-me-key-2024"))
            .addFilter(switchUserFilter());
        return http.build();
    }

    @Bean
    SecurityFilterChain legacy(HttpSecurity http) throws Exception {
        http.authorizeRequests()
            .antMatchers("/admin").hasRole("ADMIN")
            .antMatchers("/admin/**").hasRole("ADMIN")
            .antMatchers("/signup")
            .permitAll();
        return http.build();
    }

    @Bean
    WebSecurityCustomizer ignore() { return web -> web.ignoring().requestMatchers("/internal/**"); }

    @Bean
    SwitchUserFilter switchUserFilter() { return new SwitchUserFilter(); }

    @Bean
    HttpFirewall firewall() {
        StrictHttpFirewall fw = new StrictHttpFirewall();
        fw.setAllowSemicolon(true);
        fw.setAllowUrlEncodedSlash(false);
        return fw;
    }
}
