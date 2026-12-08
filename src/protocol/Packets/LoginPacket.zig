const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const LoginPacket = struct {
    clientNetworkVersion: i32,
    connectionRequest: []const u8,

    pub fn read(stream: *BinaryStream) !LoginPacket {
        const clientNetworkVersion = try stream.readI32(.big);
        const connectionRequest = try stream.readVarString();
        return .{
            .clientNetworkVersion = clientNetworkVersion,
            .connectionRequest = connectionRequest,
        };
    }

    pub fn write(self: LoginPacket, stream: *BinaryStream) !void {
        try stream.writeI32(self.clientNetworkVersion, .big);
        try stream.writeVarString(self.connectionRequest);
    }
};
