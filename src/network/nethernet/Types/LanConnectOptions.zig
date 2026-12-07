const std = @import("std");

pub const LanConnectOptions = struct {
    remoteId: u64,
    address: std.Io.net.IpAddress,
    bindAddress: std.Io.net.IpAddress = .{ .ip4 = .{ .bytes = .{ 0, 0, 0, 0 }, .port = 0 } },
    connectionId: u64 = 0,
    retransmitIntervalMs: u32 = 500,
    negotiationTimeoutMs: u32 = 15_000,
};
