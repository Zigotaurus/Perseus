const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ResourcePackChunkRequestPacket = struct {
    resourceName: []const u8,
    chunk: i32,

    pub fn read(stream: *BinaryStream) !ResourcePackChunkRequestPacket {
        const resourceName = try stream.readVarString();
        const chunk = try stream.readI32(.little);
        if (chunk < 0) return error.InvalidChunk;
        return .{
            .resourceName = resourceName,
            .chunk = chunk,
        };
    }

    pub fn write(self: ResourcePackChunkRequestPacket, stream: *BinaryStream) !void {
        if (self.chunk < 0) return error.InvalidChunk;
        try stream.writeVarString(self.resourceName);
        try stream.writeI32(self.chunk, .little);
    }
};
