const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const Vec2 = struct {
    x: f32,
    y: f32,

    pub fn read(stream: *BinaryStream) !Vec2 {
        const x = try stream.readF32(.little);
        const y = try stream.readF32(.little);
        return .{ .x = x, .y = y };
    }

    pub fn write(self: Vec2, stream: *BinaryStream) !void {
        try stream.writeF32(self.x, .little);
        try stream.writeF32(self.y, .little);
    }
};
