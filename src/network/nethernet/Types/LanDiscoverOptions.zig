const std = @import("std");
const ServerAdvertisement = @import("ServerAdvertisement.zig").ServerAdvertisement;

pub const LanServerCallback = *const fn (
    networkId: u64,
    address: std.Io.net.IpAddress,
    advertisement: ServerAdvertisement,
    context: ?*anyopaque,
) bool;

pub const LanDiscoverOptions = struct {
    networkId: u64 = 0,
    bindAddress: std.Io.net.IpAddress = .{ .ip4 = .{ .bytes = .{ 0, 0, 0, 0 }, .port = 0 } },
    targetAddress: std.Io.net.IpAddress = .{ .ip4 = .{ .bytes = .{ 255, 255, 255, 255 }, .port = 7551 } },
    timeoutMs: u32 = 2_000,
    retryIntervalMs: u32 = 500,
};
