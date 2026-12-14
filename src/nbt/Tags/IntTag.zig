const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

pub const IntTag = struct {
    pub const tagType: TagType = .Int;

    name: []const u8 = "",
    value: i32 = 0,

    pub inline fn read(stream: *BinaryStream, options: Options) !IntTag {
        const value = if (options.varInt)
            try stream.readZigZag()
        else
            try stream.readI32(options.endian);
        return .{ .value = value };
    }

    pub fn write(self: IntTag, stream: *BinaryStream, options: Options) !void {
        if (options.varInt)
            try stream.writeZigZag(self.value)
        else
            try stream.writeI32(self.value, options.endian);
    }

    pub fn getPayloadSize(self: IntTag, options: Options) !usize {
        return if (options.varInt) BinaryStream.sizeOfVarInt(self.value) else @sizeOf(i32);
    }
};
