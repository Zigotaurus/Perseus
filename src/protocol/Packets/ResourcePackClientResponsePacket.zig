const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ResourcePackClientResponse = @import("../Types/ResourcePackClientResponse.zig").ResourcePackClientResponse;

pub const ResourcePackClientResponsePacket = struct {
    response: ResourcePackClientResponse,

    pub fn read(stream: *BinaryStream) !ResourcePackClientResponsePacket {
        return .{ .response = try ResourcePackClientResponse.read(stream) };
    }

    pub fn write(self: ResourcePackClientResponsePacket, stream: *BinaryStream) !void {
        try self.response.write(stream);
    }
};
