const std = @import("std");
const builtin = @import("builtin");
const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const IntTag = @import("./IntTag.zig").IntTag;
const Options = @import("../Types/Options.zig").Options;

pub const IntArrayTag = struct {
    pub const tagType: TagType = .IntArray;

    name: []const u8 = "",
    value: []const i32 = &.{},

    pub inline fn read(stream: *BinaryStream, options: Options) !IntArrayTag {
        const raw = (try IntTag.read(stream, options)).value;
        if (raw < 0) return error.InvalidLength;
        const count: usize = @intCast(raw);
        if (options.limits) |l| {
            if (count > l.maximumArrayElements) return error.MaxArrayElementsExceeded;
        }
        if (count == 0) return .{ .value = &.{} };

        const minBytes = if (options.varInt) count else count * @sizeOf(i32);
        if (minBytes > stream.bytes.len - stream.offset) return error.EndOfStream;

        const values = try options.allocator.alloc(i32, count);
        errdefer options.allocator.free(values);

        if (options.varInt) {
            for (values) |*v| v.* = try stream.readZigZag();
        } else {
            for (values) |*v| v.* = try stream.readI32(options.endian);
        }
        return .{ .value = values };
    }

    pub fn deinit(self: IntArrayTag, allocator: std.mem.Allocator) void {
        if (self.value.len != 0) allocator.free(self.value);
    }

    pub fn write(self: IntArrayTag, stream: *BinaryStream, options: Options) !void {
        if (self.value.len > 16 * 1024 * 1024) return error.InvalidLength;
        if (options.varInt) try stream.writeZigZag(@intCast(self.value.len)) else try stream.writeI32(@intCast(self.value.len), options.endian);
        if (!options.varInt and options.endian == builtin.cpu.arch.endian()) {
            try stream.writeBytes(std.mem.sliceAsBytes(self.value));
            return;
        }
        if (options.varInt) {
            for (self.value) |v| try stream.writeZigZag(v);
        } else {
            for (self.value) |v| try stream.writeI32(v, options.endian);
        }
    }

    pub fn getPayloadSize(self: IntArrayTag, options: Options) !usize {
        if (self.value.len > 16 * 1024 * 1024) return error.InvalidLength;
        var size: usize = if (options.varInt) BinaryStream.sizeOfVarInt(@as(i32, @intCast(self.value.len))) else @sizeOf(i32);
        if (!options.varInt) return size + self.value.len * @sizeOf(i32);
        for (self.value) |v| size += BinaryStream.sizeOfVarInt(v);
        return size;
    }
};
