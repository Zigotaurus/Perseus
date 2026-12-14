const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ExperimentToggle = struct {
    name: []const u8,
    enabled: bool,

    pub fn read(stream: *BinaryStream) !ExperimentToggle {
        const name = try stream.readVarString();
        const enabled = try stream.readBool();
        return .{ .name = name, .enabled = enabled };
    }

    pub fn write(self: ExperimentToggle, stream: *BinaryStream) !void {
        try stream.writeVarString(self.name);
        try stream.writeBool(self.enabled);
    }
};
