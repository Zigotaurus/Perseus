const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const Uuid = @import("./Uuid.zig").Uuid;

pub const PackIdVersion = struct {
    uuid: Uuid = .{},
    version: []const u8 = "",

    pub fn read(stream: *BinaryStream) !PackIdVersion {
        const uuid = try Uuid.read(stream);
        const version = try stream.readVarString();
        return .{ .uuid = uuid, .version = version };
    }

    pub fn write(self: PackIdVersion, stream: *BinaryStream) !void {
        try self.uuid.write(stream);
        try stream.writeVarString(self.version);
    }
};
