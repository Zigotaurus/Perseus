const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const BlockPos = struct {
    x: i32,
    y: i32,
    z: i32,

    pub fn read(stream: *BinaryStream) !BlockPos {
        const x = try stream.readZigZag();
        const y = try stream.readZigZag();
        const z = try stream.readZigZag();
        return .{ .x = x, .y = y, .z = z };
    }

    pub fn write(self: BlockPos, stream: *BinaryStream) !void {
        try stream.writeZigZag(self.x);
        try stream.writeZigZag(self.y);
        try stream.writeZigZag(self.z);
    }
};
