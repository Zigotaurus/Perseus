const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

pub const DoubleTag = struct {
    pub const tagType: TagType = .Double;

    name: []const u8 = "",
    value: f64 = 0,

    pub inline fn read(stream: *BinaryStream, options: Options) !DoubleTag {
        return .{ .value = try stream.readF64(options.endian) };
    }

    pub fn write(self: DoubleTag, stream: *BinaryStream, options: Options) !void {
        try stream.writeF64(self.value, options.endian);
    }

    pub fn getPayloadSize(_: DoubleTag, _: Options) !usize {
        return @sizeOf(f64);
    }
};
