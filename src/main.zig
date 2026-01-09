const std = @import("std");
const httpz = @import("httpz");
const router = @import("router.zig");
const cfg = @import("config.zig");
const db = @import("db.zig");
const log = @import("log");
const application = @import("app.zig");


pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    const config = try cfg.loadConfig(allocator);

    var repo = db.Repository{.pool = undefined};
    try repo.init(config.dsn);
    defer repo.deinit();

    var logs = try log.Pool.init(allocator, .{.level = config.logLevel});
    defer logs.deinit();

    const app = application.App{ .repo = &repo, .logger = logs };

    var server = try httpz.Server(application.App).init(allocator, .{ .port = config.port }, app);
    defer {
        server.stop();
        server.deinit();
    }

    router.bootstrapRouter(&server) catch {
        return error.RouterBootstrapFailed;
    };

    try server.listen();
}
