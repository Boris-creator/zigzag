const db = @import("db.zig");
const log = @import("log");

pub const App = struct {
    repo: *db.Repository,
    logger: *log.Pool
};