const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const SyncedPlayerMovementSettings = struct {
    rewindHistorySize: i32,
    serverAuthoritativeBlockBreaking: bool,

    pub fn read(stream: *BinaryStream) !SyncedPlayerMovementSettings {
        const rewindHistorySize = try stream.readZigZag();
        const serverAuthoritativeBlockBreaking = try stream.readBool();
        return .{ .rewindHistorySize = rewindHistorySize, .serverAuthoritativeBlockBreaking = serverAuthoritativeBlockBreaking };
    }

    pub fn write(self: SyncedPlayerMovementSettings, stream: *BinaryStream) !void {
        try stream.writeZigZag(self.rewindHistorySize);
        try stream.writeBool(self.serverAuthoritativeBlockBreaking);
    }
};
