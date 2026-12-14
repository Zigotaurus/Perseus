const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ClientStoreEntryPointConfiguration = struct {
    storeId: []const u8,
    storeName: []const u8,

    pub fn read(stream: *BinaryStream) !ClientStoreEntryPointConfiguration {
        const storeId = try stream.readVarString();
        const storeName = try stream.readVarString();
        return .{ .storeId = storeId, .storeName = storeName };
    }

    pub fn write(self: ClientStoreEntryPointConfiguration, stream: *BinaryStream) !void {
        try stream.writeVarString(self.storeId);
        try stream.writeVarString(self.storeName);
    }
};
