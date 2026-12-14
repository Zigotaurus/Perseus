const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const Nbt = @import("../../nbt/root.zig");
const CompoundTag = Nbt.CompoundTag;
const GameType = @import("../Enums/GameType.zig").GameType;
const LevelSettings = @import("../Types/LevelSettings.zig").LevelSettings;
const NetworkPermissions = @import("../Types/NetworkPermissions.zig").NetworkPermissions;
const ServerBlockProperty = @import("../Types/ServerBlockProperty.zig").ServerBlockProperty;
const ServerConfigurationJoinInfo = @import("../Types/ServerConfigurationJoinInfo.zig").ServerConfigurationJoinInfo;
const ServerTelemetryData = @import("../Types/ServerTelemetryData.zig").ServerTelemetryData;
const SyncedPlayerMovementSettings = @import("../Types/SyncedPlayerMovementSettings.zig").SyncedPlayerMovementSettings;
const Uuid = @import("../Types/Uuid.zig").Uuid;
const Vec2 = @import("../Types/Vec2.zig").Vec2;
const Vec3 = @import("../Types/Vec3.zig").Vec3;

pub const StartGamePacket = struct {
    entityId: i64,
    runtimeId: u64,
    gameType: GameType,
    position: Vec3,
    rotation: Vec2,
    settings: LevelSettings,
    levelId: []const u8,
    levelName: []const u8,
    templateContentIdentity: []const u8,
    trial: bool,
    movementSettings: SyncedPlayerMovementSettings,
    levelCurrentTime: u64,
    enchantmentSeed: i32,
    blockProperties: []const ServerBlockProperty = &.{},
    multiplayerCorrelationId: []const u8,
    enableItemStackNetManager: bool,
    serverVersion: []const u8,
    playerPropertyData: CompoundTag = .{},
    serverBlockTypeRegistryChecksum: u64,
    worldTemplateId: Uuid,
    serverEnabledClientSideGeneration: bool,
    blockNetworkIdsAreHashes: bool,
    networkPermissions: NetworkPermissions,
    serverConfigurationJoinInfo: ?ServerConfigurationJoinInfo,
    serverTelemetryData: ServerTelemetryData,

    pub fn read(stream: *BinaryStream, storage: []ServerBlockProperty) !StartGamePacket {
        const entityId = try stream.readVarInt64();
        const runtimeId = try stream.readVarUint64();
        const gameType: GameType = @fromBackingInt(try stream.readZigZag());
        const position = try Vec3.read(stream);
        const rotation = try Vec2.read(stream);
        const settings = try LevelSettings.read(stream);
        const levelId = try stream.readVarString();
        const levelName = try stream.readVarString();
        const templateContentIdentity = try stream.readVarString();
        const trial = try stream.readBool();
        const movementSettings = try SyncedPlayerMovementSettings.read(stream);
        const levelCurrentTime = try stream.readU64(.little);
        const enchantmentSeed = try stream.readZigZag();

        const count = try stream.readVarUint32();
        if (count > storage.len) return error.TooManyBlockProperties;

        const properties = storage[0..count];
        var readProperties: usize = 0;
        errdefer for (properties[0..readProperties]) |*property| property.deinit();
        for (properties) |*property| {
            property.* = try ServerBlockProperty.read(stream);
            readProperties += 1;
        }

        const multiplayerCorrelationId = try stream.readVarString();
        const enableItemStackNetManager = try stream.readBool();
        const serverVersion = try stream.readVarString();
        const tag = try Nbt.Tag.read(stream, .Network);
        errdefer tag.deinit(Nbt.Options.Network.allocator);
        if (tag != .Compound) return error.InvalidCompoundTag;
        const playerPropertyData = tag.Compound;
        const serverBlockTypeRegistryChecksum = try stream.readU64(.little);
        const worldTemplateId = try Uuid.read(stream);
        const serverEnabledClientSideGeneration = try stream.readBool();
        const blockNetworkIdsAreHashes = try stream.readBool();
        const networkPermissions = try NetworkPermissions.read(stream);
        const serverConfigurationJoinInfo = if (try stream.readBool()) try ServerConfigurationJoinInfo.read(stream) else null;
        const serverTelemetryData = try ServerTelemetryData.read(stream);
        return .{
            .entityId = entityId,
            .runtimeId = runtimeId,
            .gameType = gameType,
            .position = position,
            .rotation = rotation,
            .settings = settings,
            .levelId = levelId,
            .levelName = levelName,
            .templateContentIdentity = templateContentIdentity,
            .trial = trial,
            .movementSettings = movementSettings,
            .levelCurrentTime = levelCurrentTime,
            .enchantmentSeed = enchantmentSeed,
            .blockProperties = properties,
            .multiplayerCorrelationId = multiplayerCorrelationId,
            .enableItemStackNetManager = enableItemStackNetManager,
            .serverVersion = serverVersion,
            .playerPropertyData = playerPropertyData,
            .serverBlockTypeRegistryChecksum = serverBlockTypeRegistryChecksum,
            .worldTemplateId = worldTemplateId,
            .serverEnabledClientSideGeneration = serverEnabledClientSideGeneration,
            .blockNetworkIdsAreHashes = blockNetworkIdsAreHashes,
            .networkPermissions = networkPermissions,
            .serverConfigurationJoinInfo = serverConfigurationJoinInfo,
            .serverTelemetryData = serverTelemetryData,
        };
    }

    pub fn write(self: StartGamePacket, stream: *BinaryStream) !void {
        try stream.writeVarInt64(self.entityId);
        try stream.writeVarUint64(self.runtimeId);
        try stream.writeZigZag(@backingInt(self.gameType));
        try self.position.write(stream);
        try self.rotation.write(stream);
        try self.settings.write(stream);
        try stream.writeVarString(self.levelId);
        try stream.writeVarString(self.levelName);
        try stream.writeVarString(self.templateContentIdentity);
        try stream.writeBool(self.trial);
        try self.movementSettings.write(stream);
        try stream.writeU64(self.levelCurrentTime, .little);
        try stream.writeZigZag(self.enchantmentSeed);
        if (self.blockProperties.len > 0xffffffff) return error.TooManyBlockProperties;
        try stream.writeVarUint32(@intCast(self.blockProperties.len));
        for (self.blockProperties) |property| try property.write(stream);
        try stream.writeVarString(self.multiplayerCorrelationId);
        try stream.writeBool(self.enableItemStackNetManager);
        try stream.writeVarString(self.serverVersion);
        try (Nbt.Tag{ .Compound = self.playerPropertyData }).write(stream, .Network);
        try stream.writeU64(self.serverBlockTypeRegistryChecksum, .little);
        try self.worldTemplateId.write(stream);
        try stream.writeBool(self.serverEnabledClientSideGeneration);
        try stream.writeBool(self.blockNetworkIdsAreHashes);
        try self.networkPermissions.write(stream);
        try stream.writeBool(self.serverConfigurationJoinInfo != null);
        if (self.serverConfigurationJoinInfo) |info| try info.write(stream);
        try self.serverTelemetryData.write(stream);
    }

    pub fn deinit(self: *StartGamePacket) void {
        for (self.blockProperties) |*property| @constCast(property).deinit();
        self.playerPropertyData.deinit(Nbt.Options.Network.allocator);
        self.playerPropertyData = .{};
    }
};
