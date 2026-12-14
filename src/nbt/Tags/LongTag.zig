const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

pub const LongTag = struct {
    pub const tagType: TagType = .Long;

    name: []const u8 = "",
    value: i64 = 0,

    pub inline fn read(stream: *BinaryStream, options: Options) !LongTag {
        const value = if (options.varInt)
            try stream.readVarInt64()
        else
            try stream.readI64(options.endian);
        return .{ .value = value };
    }

    pub fn write(self: LongTag, stream: *BinaryStream, options: Options) !void {
        if (options.varInt)
            try stream.writeVarInt64(self.value)
        else
            try stream.writeI64(self.value, options.endian);
    }

    pub fn getPayloadSize(self: LongTag, options: Options) !usize {
        return if (options.varInt) BinaryStream.sizeOfVarInt(self.value) else @sizeOf(i64);
    }
};
