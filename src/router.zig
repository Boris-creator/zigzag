const httpz = @import("httpz");
const item = @import("api/item.zig");
const db = @import("db.zig");
const application = @import("app.zig");

pub fn bootstrapRouter(server: *httpz.Server(application.App)) !void {
    var router = try server.router(.{});


    router.post("/api/item", actionCreate, .{});
    router.get("/api/item/:id", actionGet, .{});
}

fn actionGet(app: application.App, req: *httpz.Request, res: *httpz.Response) !void {
    const handler = item.handler{ .repo = app.repo, .logger = app.logger };
    return handler.getItem(req, res);
}

fn actionCreate(app: application.App, req: *httpz.Request, res: *httpz.Response) !void {
    const handler = item.handler{ .repo = app.repo, .logger = app.logger };
    return handler.createItem(req, res);
}