const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const IntTag = @import("./IntTag.zig").IntTag;
const Options = @import("../Types/Options.zig").Options;

pub const ByteArrayTag = struct {
    pub const tagType: TagType = .ByteArray;

    name: []const u8 = "",
    value: []const u8 = &.{},

    pub inline fn read(stream: *BinaryStream, options: Options) !ByteArrayTag {
        const raw = (try IntTag.read(stream, options)).value;
        if (raw < 0) return error.InvalidLength;
        const count: usize = @intCast(raw);
        if (options.limits) |l| {
            if (count > l.maximumArrayElements) return error.MaxArrayElementsExceeded;
        }
        if (count > stream.bytes.len - stream.offset) return error.EndOfStream;
        return .{ .value = try stream.readBytes(count) };
    }

    pub fn write(self: ByteArrayTag, stream: *BinaryStream, options: Options) !void {
        if (self.value.len > 16 * 1024 * 1024) return error.InvalidLength;
        try (IntTag{ .value = @intCast(self.value.len) }).write(stream, options);
        try stream.writeBytes(self.value);
    }

    pub fn getPayloadSize(self: ByteArrayTag, options: Options) !usize {
        if (self.value.len > 16 * 1024 * 1024) return error.InvalidLength;
        return (try (IntTag{ .value = @intCast(self.value.len) }).getPayloadSize(options)) + self.value.len;
    }
};
