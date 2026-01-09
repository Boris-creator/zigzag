const httpz = @import("httpz");
const item = @import("api/item.zig");
const db = @import("db.zig");

pub fn bootstrapRouter(server: *httpz.Server(*db.Repository)) !void {
    var router = try server.router(.{});

    
    //const action = fn(req: *httpz.Request, res: *httpz.Response) void {
        //return handler.getItem(req, res);
    //};
    

    router.get("/api/item/:id", action, .{});
}

fn action(repo: *db.Repository,req: *httpz.Request, res: *httpz.Response) !void {
    const handler = item.handler{ .repo = repo };
    return handler.getItem(req, res);
}