const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const DimensionType = struct {
    value: i32,

    pub fn read(stream: *BinaryStream) !DimensionType {
        return .{ .value = try stream.readZigZag() };
    }

    pub fn write(self: DimensionType, stream: *BinaryStream) !void {
        try stream.writeZigZag(self.value);
    }
};
