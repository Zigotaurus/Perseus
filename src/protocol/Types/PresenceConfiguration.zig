const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const PresenceConfiguration = struct {
    richPresenceId: ?[]const u8 = null,

    pub fn read(stream: *BinaryStream) !PresenceConfiguration {
        if (!(try stream.readBool())) return .{};
        return .{ .richPresenceId = try stream.readVarString() };
    }

    pub fn write(self: PresenceConfiguration, stream: *BinaryStream) !void {
        try stream.writeBool(self.richPresenceId != null);
        if (self.richPresenceId) |value| try stream.writeVarString(value);
    }
};
