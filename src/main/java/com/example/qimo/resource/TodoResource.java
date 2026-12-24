package com.example.qimo.resource;

import com.example.qimo.model.User;
import com.example.qimo.service.TodoService;
import com.example.qimo.util.AuthContext;
import javax.ws.rs.GET;
import javax.ws.rs.Path;
import javax.ws.rs.Produces;
import javax.ws.rs.core.Context;
import javax.ws.rs.core.HttpHeaders;
import javax.ws.rs.core.MediaType;

import java.util.Map;

@Path("/todos")
@Produces(MediaType.APPLICATION_JSON)
public class TodoResource {

    @GET
    public Map<String, Object> todos(@Context HttpHeaders headers) {
        User user = AuthContext.require(headers);
        return TodoService.todos(user);
    }
}
