package com.acme.repo;

@RepositoryRestResource(path = "users")
public interface UserRepository extends JpaRepository<User, Long> {
}

@RepositoryRestResource(exported = false)
interface AuditRepository extends JpaRepository<AuditEntry, Long> {
}
