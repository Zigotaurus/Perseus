const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const RequestChunkRadiusPacket = struct {
    chunkRadius: i32,
    maxChunkRadius: u8,

    pub fn read(stream: *BinaryStream) !RequestChunkRadiusPacket {
        const chunkRadius = try stream.readZigZag();
        const maxChunkRadius = try stream.readU8();
        return .{ .chunkRadius = chunkRadius, .maxChunkRadius = maxChunkRadius };
    }

    pub fn write(self: RequestChunkRadiusPacket, stream: *BinaryStream) !void {
        try stream.writeZigZag(self.chunkRadius);
        try stream.writeU8(self.maxChunkRadius);
    }
};
