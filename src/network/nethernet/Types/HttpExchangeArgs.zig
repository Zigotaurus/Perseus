const std = @import("std");

const HttpConnectOptions = @import("./HttpConnectOptions.zig").HttpConnectOptions;

pub const HttpExchangeArgs = struct {
    io: std.Io,
    allocator: std.mem.Allocator,
    options: HttpConnectOptions,
    method: []const u8,
    path: []const u8,
    contentType: ?[]const u8,
    accept: []const u8,
    body: []const u8,
    output: []u8,
    maxResponseLen: usize,
};
