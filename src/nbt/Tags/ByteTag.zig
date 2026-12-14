const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

pub const ByteTag = struct {
    pub const tagType: TagType = .Byte;

    name: []const u8 = "",
    value: u8 = 0,

    pub inline fn read(stream: *BinaryStream, _: Options) !ByteTag {
        return .{ .value = try stream.readU8() };
    }

    pub fn write(self: ByteTag, stream: *BinaryStream, _: Options) !void {
        try stream.writeU8(self.value);
    }

    pub fn getPayloadSize(_: ByteTag, _: Options) !usize {
        return @sizeOf(u8);
    }
};
