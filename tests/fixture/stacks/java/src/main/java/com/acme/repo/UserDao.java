package com.acme.repo;

public class UserDao {
    public User findByName(Connection conn, String name) throws SQLException {
        String sql = "SELECT * FROM users WHERE name = '" + name + "'";
        ResultSet bad = conn.createStatement().executeQuery(sql);
        String byFormat = String.format("SELECT id FROM users WHERE email = '%s'", name);
        List<User> rows = jdbcTemplate.query(sql + " ORDER BY " + sort, mapper);
        PreparedStatement ps = conn.prepareStatement("SELECT * FROM users WHERE name = ?");
        ps.setString(1, name);
        String safe = "SELECT * FROM users " + "WHERE active = true";
        log.info("Fetching users where name=" + name);
        return em.createQuery("select u from User u where u.name = :name", User.class).setParameter("name", name).getSingleResult();
    }
}
