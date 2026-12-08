const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const RequestNetworkSettingsPacket = struct {
    clientNetworkVersion: i32,

    pub fn read(stream: *BinaryStream) !RequestNetworkSettingsPacket {
        return .{
            .clientNetworkVersion = try stream.readI32(.big),
        };
    }

    pub fn write(self: RequestNetworkSettingsPacket, stream: *BinaryStream) !void {
        try stream.writeI32(self.clientNetworkVersion, .big);
    }
};
