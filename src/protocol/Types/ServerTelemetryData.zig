const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const ServerTelemetryData = struct {
    serverId: []const u8,
    scenarioId: []const u8,
    worldId: []const u8,
    ownerId: []const u8,

    pub fn read(stream: *BinaryStream) !ServerTelemetryData {
        const serverId = try stream.readVarString();
        const scenarioId = try stream.readVarString();
        const worldId = try stream.readVarString();
        const ownerId = try stream.readVarString();
        return .{ .serverId = serverId, .scenarioId = scenarioId, .worldId = worldId, .ownerId = ownerId };
    }

    pub fn write(self: ServerTelemetryData, stream: *BinaryStream) !void {
        try stream.writeVarString(self.serverId);
        try stream.writeVarString(self.scenarioId);
        try stream.writeVarString(self.worldId);
        try stream.writeVarString(self.ownerId);
    }
};
