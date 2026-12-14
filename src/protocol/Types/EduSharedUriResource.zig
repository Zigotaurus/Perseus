const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const EduSharedUriResource = struct {
    buttonName: []const u8,
    linkUri: []const u8,

    pub fn read(stream: *BinaryStream) !EduSharedUriResource {
        const buttonName = try stream.readVarString();
        const linkUri = try stream.readVarString();
        return .{ .buttonName = buttonName, .linkUri = linkUri };
    }

    pub fn write(self: EduSharedUriResource, stream: *BinaryStream) !void {
        try stream.writeVarString(self.buttonName);
        try stream.writeVarString(self.linkUri);
    }
};
