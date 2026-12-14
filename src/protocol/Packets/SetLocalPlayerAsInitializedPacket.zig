const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const SetLocalPlayerAsInitializedPacket = struct {
    playerId: u64,

    pub fn read(stream: *BinaryStream) !SetLocalPlayerAsInitializedPacket {
        return .{ .playerId = try stream.readVarUint64() };
    }

    pub fn write(self: SetLocalPlayerAsInitializedPacket, stream: *BinaryStream) !void {
        try stream.writeVarUint64(self.playerId);
    }
};
