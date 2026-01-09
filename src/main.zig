const std = @import("std");
const httpz = @import("httpz");
const router = @import("router.zig");
const cfg = @import("config.zig");
const db = @import("db.zig");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    const config = try cfg.loadConfig(allocator);

    var repo = db.Repository{.pool = undefined};
    try repo.init(config.dsn);
    defer repo.deinit();

    var server = try httpz.Server(*db.Repository).init(allocator, .{ .port = config.port }, &repo);
    defer {
        server.stop();
        server.deinit();
    }

    router.bootstrapRouter(&server) catch {
        return error.RouterBootstrapFailed;
    };

    try server.listen();
}
