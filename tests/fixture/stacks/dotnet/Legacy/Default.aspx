<%@ Page Language="C#" ValidateRequest="false" EnableViewStateMac="false" %>
<p>Hello <%= Request.QueryString["name"] %></p>
<p>Hello <%: Request.QueryString["name"] %></p>
