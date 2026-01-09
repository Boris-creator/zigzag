const dotenv = @import("dotenv");
const std = @import("std");
const log = @import("log");

const Config = struct {
    logLevel: log.Level = log.Level.Debug,
    port: u16,
    dsn: []const u8,
};

pub fn loadConfig(alloc: std.mem.Allocator) !Config {
    var env = try dotenv.initWithPath(alloc, ".env", 1024 * 1024, true);
    defer env.deinit();

    const port = env.parseU16WithDefault("PORT", 8008);
    const dbName = try env.getRequired("DB_NAME");
    const dbUser = try env.getRequired("DB_USER");
    const dbPass = try env.getRequired("DB_PASS");
    const dbHost = try env.getRequired("DB_HOST");

    return Config{
        .dsn = try std.fmt.allocPrint(alloc, "postgres://{s}:{s}@{s}/{s}", .{ dbUser, dbPass, dbHost, dbName }),
        .port = port,
    };
}
