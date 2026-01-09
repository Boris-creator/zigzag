const std = @import("std");
const httpz = @import("httpz");
const db = @import("../db.zig");

const response = struct {
    id: i64,
    name: []const u8,

    pub fn jsonStringify(self: *const response, jws: anytype) !void {
        try jws.beginObject();

        try jws.objectField("name");
        try jws.print("{s}", .{self.name});
        try jws.objectField("id");
        try jws.print("{d}", .{self.id});

        try jws.endObject();
    }
};

pub const handler = struct {
    repo: *db.Repository,

    pub fn getItem(self: *const handler, req: *httpz.Request, res: *httpz.Response) !void {
        const itemID = std.fmt.parseInt(usize, req.param("id").?, 10) catch {
            res.setStatus(std.http.Status.bad_request);
            return;
        };

        var da = std.heap.DebugAllocator(.{}){};
        const allocator = da.allocator();
        var arena = std.heap.ArenaAllocator.init(allocator);
        defer arena.deinit();

        const item = self.repo.getItemByID(allocator, itemID);
        if (item) |value| {
            const resp = response{.id = value.id, .name = value.name};
            res.setStatus(std.http.Status.ok);
            try res.json(resp, .{});
        } else |err| switch (err) {
            error.ItemNotFound => {
                std.debug.print("Item not found", .{});
                res.setStatus(std.http.Status.not_found);
            },
            else => {
                std.debug.print("get item by id: {any}", .{err});
                res.setStatus(std.http.Status.internal_server_error);
            }, 
        }
    }
};

