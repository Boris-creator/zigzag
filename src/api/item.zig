const std = @import("std");
const httpz = @import("httpz");
const log = @import("log");
const db = @import("../db.zig");

const response = struct {
    id: usize,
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

const createRequest = struct {
    name: []const u8,

    pub fn jsonStringify(self: *const response, jws: anytype) !void {
        try jws.beginObject();

        try jws.objectField("name");
        try jws.print("{s}", .{self.name});

        try jws.endObject();
    }

    pub fn validate(self: *const createRequest) bool {
        // TODO: use https://github.com/karlseguin/validate.zig
        return self.name.len < 255 and self.name.len >= 3;
    }
};

pub const handler = struct {
    repo: *db.Repository,
    logger: *log.Pool,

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
                self.logger.debug().string("error", "Item not found").log();
                res.setStatus(std.http.Status.not_found);
            },
            else => {
                self.logger.err().err(err).string("action", "get item by id").log();
                res.setStatus(std.http.Status.internal_server_error);
            }, 
        }
    }

    pub fn createItem(self: *const handler, req: *httpz.Request, res: *httpz.Response) !void {
        var da = std.heap.DebugAllocator(.{}){};
        const allocator = da.allocator();
        var arena = std.heap.ArenaAllocator.init(allocator);
        defer arena.deinit();

        const reqBody = req.body();
        const item = std.json.parseFromSliceLeaky(
            createRequest,
            allocator,
            reqBody.?,
            .{.ignore_unknown_fields = true},
        ) catch {
            res.setStatus(std.http.Status.bad_request);
            return;
        };

        if (!item.validate()) {
            res.setStatus(std.http.Status.bad_request);
            return;
        }

        const id = self.repo.createItem(item.name) catch |err| {
            self.logger.err().err(err).string("action", "create item").log();
            res.setStatus(std.http.Status.internal_server_error);
            
            return;
        };
        
        const resp = response{.id = id, .name = item.name};
        res.setStatus(std.http.Status.ok);
        try res.json(resp, .{});
    }
};

