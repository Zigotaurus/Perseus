const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ResourcePackChunkDataPacket = struct {
    resourceName: []const u8,
    chunkId: u32,
    byteOffset: u64,
    chunkData: []const u8,

    pub fn read(stream: *BinaryStream) !ResourcePackChunkDataPacket {
        const resourceName = try stream.readVarString();
        const chunkId = try stream.readU32(.little);
        const byteOffset = try stream.readU64(.little);
        const chunkData = try stream.readVarString();
        return .{ .resourceName = resourceName, .chunkId = chunkId, .byteOffset = byteOffset, .chunkData = chunkData };
    }

    pub fn write(self: ResourcePackChunkDataPacket, stream: *BinaryStream) !void {
        try stream.writeVarString(self.resourceName);
        try stream.writeU32(self.chunkId, .little);
        try stream.writeU64(self.byteOffset, .little);
        try stream.writeVarString(self.chunkData);
    }
};
