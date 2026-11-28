<#assign ex = "freemarker.template.utility.Execute"?new()>
<p>${user.bio?no_esc}</p>
<p>${user.name}</p>
<p>${user.newsletter?string("yes", "no")}</p>
