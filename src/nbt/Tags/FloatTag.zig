const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

pub const FloatTag = struct {
    pub const tagType: TagType = .Float;

    name: []const u8 = "",
    value: f32 = 0,

    pub inline fn read(stream: *BinaryStream, options: Options) !FloatTag {
        return .{ .value = try stream.readF32(options.endian) };
    }

    pub fn write(self: FloatTag, stream: *BinaryStream, options: Options) !void {
        try stream.writeF32(self.value, options.endian);
    }

    pub fn getPayloadSize(_: FloatTag, _: Options) !usize {
        return @sizeOf(f32);
    }
};
