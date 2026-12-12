const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ContentIdentity = struct {
    identity: []const u8 = "",

    pub fn read(stream: *BinaryStream) !ContentIdentity {
        return .{ .identity = try stream.readVarString() };
    }

    pub fn write(self: ContentIdentity, stream: *BinaryStream) !void {
        try stream.writeVarString(self.identity);
    }
};
