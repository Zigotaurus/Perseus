const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

pub const EndTag = struct {
    pub const tagType: TagType = .End;

    pub inline fn read(_: *BinaryStream, _: Options) !EndTag {
        return .{};
    }

    pub fn write(_: EndTag, _: *BinaryStream, _: Options) !void {}

    pub fn getPayloadSize(_: EndTag, _: Options) !usize {
        return 0;
    }
};
