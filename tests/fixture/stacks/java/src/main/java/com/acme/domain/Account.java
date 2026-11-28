package com.acme.domain;

@Entity
public class Account {
    @Id private Long id;
    private String displayName;
    private String role;

    @JsonIgnore
    private Long tenantId;

    @JsonProperty(access = JsonProperty.Access.READ_ONLY)
    private boolean emailVerified;
}
