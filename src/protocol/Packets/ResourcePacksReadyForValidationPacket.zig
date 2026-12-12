const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ResourcePacksReadyForValidationPacket = struct {
    pub fn read(stream: *BinaryStream) !ResourcePacksReadyForValidationPacket {
        _ = stream;
        return .{};
    }

    pub fn write(self: ResourcePacksReadyForValidationPacket, stream: *BinaryStream) !void {
        _ = self;
        _ = stream;
    }
};
