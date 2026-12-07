const std = @import("std");

pub const NetherNetClientOptions = struct {
    networkId: u64 = 0,
    rtcAddress: std.Io.net.IpAddress = .{ .ip4 = .{ .bytes = .{ 0, 0, 0, 0 }, .port = 0 } },
    advertisedAddress: ?[4]u8 = null,
};
