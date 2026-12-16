    /*
      Document-module: <%= full_module_name %>
      <%= description %>
    */
    <%  if module_var != ns_var %>
    <%=module_var%> = rb_define_module_under(<%=ns_var%>, "<%=module_name%>");
    <%  end %>
    <% @children.each do |m| %>
    <%= m.init_def %><% end %>

    <% @children.grep(DefModuleFunction).each do |m| %>
    rb_define_singleton_method(<%=ns_var%>, "<%=m.op_map%>", <%=m.c_func%>, <%=m.n_arg%>);
    <% end %>
