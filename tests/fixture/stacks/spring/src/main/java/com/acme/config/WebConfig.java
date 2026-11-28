package com.acme.config;

@Configuration
public class WebConfig implements WebMvcConfigurer {
    @Override
    public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/**").allowedOriginPatterns("*").allowCredentials(true);
        registry.addMapping("/public/**").allowedOrigins("https://app.acme.com");
    }

    @Bean
    RedisTemplate<String, Object> redis(RedisConnectionFactory f) {
        RedisTemplate<String, Object> t = new RedisTemplate<>();
        t.setValueSerializer(new JdkSerializationRedisSerializer());
        t.setKeySerializer(new StringRedisSerializer());
        return t;
    }

    void context() {
        SecurityContextHolder.setStrategyName(SecurityContextHolder.MODE_INHERITABLETHREADLOCAL);
        SecurityContextHolder.setStrategyName(SecurityContextHolder.MODE_THREADLOCAL);
    }
}
