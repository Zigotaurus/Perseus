const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ChunkPos = struct {
    x: i32,
    z: i32,

    pub fn read(stream: *BinaryStream) !ChunkPos {
        const x = try stream.readZigZag();
        const z = try stream.readZigZag();
        return .{ .x = x, .z = z };
    }

    pub fn write(self: ChunkPos, stream: *BinaryStream) !void {
        try stream.writeZigZag(self.x);
        try stream.writeZigZag(self.z);
    }
};
