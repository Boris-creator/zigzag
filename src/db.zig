const pg = @import("pg");
const std = @import("std");

const Item = struct {
    id: usize,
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
        var result = try self.pool.query("SELECT id, name FROM items WHERE id = $1", .{itemID});
        defer result.deinit();
        const row = try result.next();
        if (row == null) {
            return error.ItemNotFound;
        }

        const id = row.?.get(i64, 0);
        const name = row.?.get([]const u8, 1);

        const itemName = std.fmt.allocPrint(allocator, "{s}", .{name}) catch "";

        return Item{ .id = @intCast(id), .name = itemName };
    }

    pub fn createItem(self: *Repository, itemName: []const u8) !usize {
        var result = try self.pool.query("INSERT INTO items(name) VALUES ($1) RETURNING id", .{itemName});
        defer result.deinit();
        const row = try result.next();
        if (row == null) {
            return error.CreateItem;
        }

        const id = row.?.get(i64, 0);

        return @intCast(id);
    }
};

