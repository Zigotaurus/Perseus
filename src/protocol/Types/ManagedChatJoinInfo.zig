const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ManagedChatJoinInfo = struct {
    enabled: bool,

    pub fn read(stream: *BinaryStream) !ManagedChatJoinInfo {
        return .{ .enabled = try stream.readBool() };
    }

    pub fn write(self: ManagedChatJoinInfo, stream: *BinaryStream) !void {
        try stream.writeBool(self.enabled);
    }
};
