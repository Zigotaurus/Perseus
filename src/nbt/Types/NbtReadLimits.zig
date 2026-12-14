const std = @import("std");

pub const NbtReadLimits = struct {
    maximumDepth: u16 = 512,
    maximumTags: usize = std.math.maxInt(usize),
    maximumListLength: usize = 16 * 1024 * 1024,
    maximumArrayElements: usize = 16 * 1024 * 1024,
};
