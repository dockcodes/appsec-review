package com.acme.messaging;

public class KafkaConfig {
    Map<String, Object> props() {
        Map<String, Object> p = new HashMap<>();
        p.put(JsonDeserializer.TRUSTED_PACKAGES, "*");
        p.put(JsonDeserializer.TRUSTED_PACKAGES, "com.acme.events");
        return p;
    }
}
