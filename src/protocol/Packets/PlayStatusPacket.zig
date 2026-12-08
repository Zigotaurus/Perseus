const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const PlayStatus = @import("../Enums/PlayStatus.zig").PlayStatus;

pub const PlayStatusPacket = struct {
    status: PlayStatus,

    pub fn read(stream: *BinaryStream) !PlayStatusPacket {
        return .{
            .status = @fromBackingInt(try stream.readI32(.big)),
        };
    }

    pub fn write(self: PlayStatusPacket, stream: *BinaryStream) !void {
        try stream.writeI32(@backingInt(self.status), .big);
    }
};
