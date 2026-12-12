const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const Uuid = struct {
    msb: u64 = 0,
    lsb: u64 = 0,

    pub fn read(stream: *BinaryStream) !Uuid {
        const msb = try stream.readU64(.little);
        const lsb = try stream.readU64(.little);
        return .{ .msb = msb, .lsb = lsb };
    }

    pub fn write(self: Uuid, stream: *BinaryStream) !void {
        try stream.writeU64(self.msb, .little);
        try stream.writeU64(self.lsb, .little);
    }
};
