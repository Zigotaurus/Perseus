const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const Uuid = @import("./Uuid.zig").Uuid;

pub const GatheringConfigurationJoinInfo = struct {
    experienceId: Uuid,
    experienceName: []const u8,
    worldId: ?Uuid = null,
    worldName: ?[]const u8 = null,
    creatorId: []const u8,
    targetId: ?Uuid = null,
    scenarioId: ?[]const u8 = null,
    serverId: ?[]const u8 = null,

    pub fn read(stream: *BinaryStream) !GatheringConfigurationJoinInfo {
        const experienceId = try Uuid.read(stream);
        const experienceName = try stream.readVarString();
        const worldId = if (try stream.readBool()) try Uuid.read(stream) else null;
        const worldName = if (try stream.readBool()) try stream.readVarString() else null;
        const creatorId = try stream.readVarString();
        const targetId = if (try stream.readBool()) try Uuid.read(stream) else null;
        const scenarioId = if (try stream.readBool()) try stream.readVarString() else null;
        const serverId = if (try stream.readBool()) try stream.readVarString() else null;
        return .{
            .experienceId = experienceId,
            .experienceName = experienceName,
            .worldId = worldId,
            .worldName = worldName,
            .creatorId = creatorId,
            .targetId = targetId,
            .scenarioId = scenarioId,
            .serverId = serverId,
        };
    }

    pub fn write(self: GatheringConfigurationJoinInfo, stream: *BinaryStream) !void {
        try self.experienceId.write(stream);
        try stream.writeVarString(self.experienceName);
        try stream.writeBool(self.worldId != null);
        if (self.worldId) |id| try id.write(stream);
        try stream.writeBool(self.worldName != null);
        if (self.worldName) |name| try stream.writeVarString(name);
        try stream.writeVarString(self.creatorId);
        try stream.writeBool(self.targetId != null);
        if (self.targetId) |id| try id.write(stream);
        try stream.writeBool(self.scenarioId != null);
        if (self.scenarioId) |id| try stream.writeVarString(id);
        try stream.writeBool(self.serverId != null);
        if (self.serverId) |id| try stream.writeVarString(id);
    }
};
