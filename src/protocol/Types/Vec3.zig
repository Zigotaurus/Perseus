const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const Vec3 = struct {
    x: f32,
    y: f32,
    z: f32,

    pub fn read(stream: *BinaryStream) !Vec3 {
        const x = try stream.readF32(.little);
        const y = try stream.readF32(.little);
        const z = try stream.readF32(.little);
        return .{ .x = x, .y = y, .z = z };
    }

    pub fn write(self: Vec3, stream: *BinaryStream) !void {
        try stream.writeF32(self.x, .little);
        try stream.writeF32(self.y, .little);
        try stream.writeF32(self.z, .little);
    }
};
