package com.acme.web;

public class DownloadServlet extends HttpServlet {
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws IOException {
        if (request.getRequestURI().startsWith("/public")) { chain.doFilter(request, response); return; }
        String path = request.getServletPath();
        InputStream in = Files.newInputStream(Paths.get("/srv/files", request.getParameter("name")));
        Path stored = uploadDir.resolve(Paths.get(part.getSubmittedFileName()).getFileName());
        response.sendRedirect(request.getParameter("next"));
        response.sendRedirect(returnUrl);
        response.sendRedirect(request.getContextPath() + "/login");
        String body = Jsoup.connect(feedUrl).get().text();
        URL api = new URL(API_BASE_URL);
        HttpURLConnection c = (HttpURLConnection) new URL(webhookUrl).openConnection();
        BeanUtils.populate(account, request.getParameterMap());
        account.setDisplayName(request.getParameter("displayName"));
    }
}
