package com.acme.web;
public class ReportServlet extends HttpServlet {
  protected void doGet(HttpServletRequest request, HttpServletResponse response) throws Exception {
    String bar = request.getParameter("q");
    response.getWriter().print(bar);
    response.getWriter().print("<p>static</p>");
    response.getWriter().print(org.owasp.encoder.Encode.forHtml(bar));
    String sql = "SELECT * FROM users WHERE name='" + bar + "'";
    String safe = "SELECT * FROM users WHERE name = ?";
    String filter = "(&(objectclass=person)(uid=" + bar + "))";
    String expr = "/Employees/Employee[@emplid='" + bar + "']";
    javax.crypto.Cipher c = javax.crypto.Cipher.getInstance("DESede/ECB/PKCS5Padding");
    javax.crypto.Cipher g = javax.crypto.Cipher.getInstance("AES/GCM/NoPadding");
    int r = new java.util.Random().nextInt();
    byte[] t = new java.security.SecureRandom().generateSeed(16);
    javax.servlet.http.Cookie k = new javax.servlet.http.Cookie("s", bar); k.setSecure(false); k.setHttpOnly(true);
    java.io.File f = new java.io.File("/var/data/" + bar);
    java.io.File ok = new java.io.File("/var/data/report.txt");
  }
}
