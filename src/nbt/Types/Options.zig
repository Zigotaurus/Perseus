const std = @import("std");
const NbtReadLimits = @import("./NbtReadLimits.zig").NbtReadLimits;

pub const Options = struct {
    endian: std.builtin.Endian = .little,
    varInt: bool = false,
    hasName: bool = true,
    stringLengthVarInt: bool = false,
    limits: ?NbtReadLimits = .{},
    allocator: std.mem.Allocator = std.heap.smp_allocator,

    pub const LittleEndian: Options = .{};
    pub const BigEndian: Options = .{ .endian = .big };
    pub const Network: Options = .{
        .endian = .little,
        .varInt = true,
        .hasName = true,
        .stringLengthVarInt = true,
    };
};
