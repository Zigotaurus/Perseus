const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const PackInstanceId = struct {
    packId: []const u8,
    version: []const u8,
    subpackName: []const u8 = "",

    pub fn read(stream: *BinaryStream) !PackInstanceId {
        const packId = try stream.readVarString();
        const version = try stream.readVarString();
        const subpackName = try stream.readVarString();
        return .{ .packId = packId, .version = version, .subpackName = subpackName };
    }

    pub fn write(self: PackInstanceId, stream: *BinaryStream) !void {
        try stream.writeVarString(self.packId);
        try stream.writeVarString(self.version);
        try stream.writeVarString(self.subpackName);
    }
};
