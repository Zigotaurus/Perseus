const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const SubChunkMetadata = struct {
    blobId: u64,

    pub fn read(stream: *BinaryStream) !SubChunkMetadata {
        return .{ .blobId = try stream.readU64(.little) };
    }

    pub fn write(self: SubChunkMetadata, stream: *BinaryStream) !void {
        try stream.writeU64(self.blobId, .little);
    }
};
