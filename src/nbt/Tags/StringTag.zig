const std = @import("std");
const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

const maxLength: usize = 16 * 1024 * 1024;

pub const StringTag = struct {
    pub const tagType: TagType = .String;

    name: []const u8 = "",
    value: []const u8 = "",

    pub inline fn read(stream: *BinaryStream, options: Options) !StringTag {
        const value = if (options.stringLengthVarInt)
            try stream.readVarString()
        else
            try stream.readString16(options.endian);
        if (value.len > maxLength) return error.StringTooLong;
        return .{ .value = value };
    }

    pub fn write(self: StringTag, stream: *BinaryStream, options: Options) !void {
        const maximum: usize = if (options.stringLengthVarInt) maxLength else std.math.maxInt(u16);
        if (self.value.len > maximum) return error.StringTooLong;
        if (options.stringLengthVarInt)
            try stream.writeVarString(self.value)
        else
            try stream.writeString16(self.value, options.endian);
    }

    pub fn getPayloadSize(self: StringTag, options: Options) !usize {
        const maximum: usize = if (options.stringLengthVarInt) maxLength else std.math.maxInt(u16);
        if (self.value.len > maximum) return error.StringTooLong;
        const prefix: usize = if (options.stringLengthVarInt) BinaryStream.sizeOfVarInt(@as(u32, @intCast(self.value.len))) else @sizeOf(u16);
        return prefix + self.value.len;
    }
};
