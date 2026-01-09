const pg = @import("pg");
const std = @import("std");

const Item = struct {
    id: i64,
    name: []const u8,
};

pub const Repository = struct {
    pool: *pg.Pool,
    pub fn init(self: *Repository, dsn: []const u8) !void {
        const allocator = std.heap.page_allocator;
        const uri = try std.Uri.parse(dsn);
        const pool = try pg.Pool.initUri(allocator, uri, pg.Pool.Opts{ .timeout = 10_000 });
        self.pool = pool;
    }
    pub fn deinit(self: *Repository) void {
        self.pool.deinit();
    }

    pub fn getItemByID(self: *Repository, allocator: std.mem.Allocator, itemID: usize) !Item {
        var result = try self.pool.query("select id, name from items where id = $1", .{itemID});
        defer result.deinit();
        const row = try result.next();
        if (row == null) {
            return error.ItemNotFound;
        }

        const id = row.?.get(i64, 0);
        const name = row.?.get([]const u8, 1);

        const itemName = std.fmt.allocPrint(allocator, "{s}", .{name}) catch "";

        return Item{ .id = id, .name = itemName };
    }
};

