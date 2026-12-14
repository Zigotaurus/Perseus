const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

pub const ShortTag = struct {
    pub const tagType: TagType = .Short;

    name: []const u8 = "",
    value: i16 = 0,

    pub inline fn read(stream: *BinaryStream, options: Options) !ShortTag {
        return .{ .value = try stream.readI16(options.endian) };
    }

    pub fn write(self: ShortTag, stream: *BinaryStream, options: Options) !void {
        try stream.writeI16(self.value, options.endian);
    }

    pub fn getPayloadSize(_: ShortTag, _: Options) !usize {
        return @sizeOf(i16);
    }
};
