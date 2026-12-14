const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const NetworkPermissions = struct {
    serverAuthSoundEnabled: bool,

    pub fn read(stream: *BinaryStream) !NetworkPermissions {
        return .{ .serverAuthSoundEnabled = try stream.readBool() };
    }

    pub fn write(self: NetworkPermissions, stream: *BinaryStream) !void {
        try stream.writeBool(self.serverAuthSoundEnabled);
    }
};
