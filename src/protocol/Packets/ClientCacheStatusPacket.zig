const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ClientCacheStatusPacket = struct {
    enabled: bool,

    pub fn read(stream: *BinaryStream) !ClientCacheStatusPacket {
        return .{ .enabled = try stream.readBool() };
    }

    pub fn write(self: ClientCacheStatusPacket, stream: *BinaryStream) !void {
        try stream.writeBool(self.enabled);
    }
};
