<p>Results for <%= request.getParameter("q") %></p>
<p>Again: ${param.q}</p>
<p>Escaped: <c:out value="${param.q}"/></p>
<p>Escaped fn: ${fn:escapeXml(param.q)}</p>
<c:out value="${comment.body}" escapeXml="false"/>
<c:out value="${comment.title}"/>
