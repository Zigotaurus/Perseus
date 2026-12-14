const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ChatRestrictionLevel = @import("../Enums/ChatRestrictionLevel.zig").ChatRestrictionLevel;
const EditorLevelMigrationVersion = @import("../Enums/EditorLevelMigrationVersion.zig").EditorLevelMigrationVersion;
const EditorWorldType = @import("../Enums/EditorWorldType.zig").EditorWorldType;
const EducationEditionOffer = @import("../Enums/EducationEditionOffer.zig").EducationEditionOffer;
const GamePublishSetting = @import("../Enums/GamePublishSetting.zig").GamePublishSetting;
const GameType = @import("../Enums/GameType.zig").GameType;
const GeneratorType = @import("../Enums/GeneratorType.zig").GeneratorType;
const PlayerPermissionLevel = @import("../Enums/PlayerPermissionLevel.zig").PlayerPermissionLevel;
const ServerEditorConnectionPolicy = @import("../Enums/ServerEditorConnectionPolicy.zig").ServerEditorConnectionPolicy;
const SharedDifficulty = @import("../Enums/SharedDifficulty.zig").SharedDifficulty;
const BlockPos = @import("./BlockPos.zig").BlockPos;
const EduSharedUriResource = @import("./EduSharedUriResource.zig").EduSharedUriResource;
const Experiments = @import("./Experiments.zig").Experiments;
const GameRulesChangedPacketData = @import("./GameRulesChangedPacketData.zig").GameRulesChangedPacketData;
const SpawnSettings = @import("./SpawnSettings.zig").SpawnSettings;

pub const LevelSettings = struct {
    seed: u64,
    spawnSettings: SpawnSettings,
    generatorType: GeneratorType,
    gameType: GameType,
    hardcore: bool,
    gameDifficulty: SharedDifficulty,
    defaultSpawnBlockPosition: BlockPos,
    achievementsDisabled: bool,
    editorWorldType: EditorWorldType,
    createdInEditor: bool,
    exportedFromEditor: bool,
    editorLevelMigrationVersion: EditorLevelMigrationVersion,
    dayCycleStopTime: i32,
    educationEditionOffer: EducationEditionOffer,
    educationFeaturesEnabled: bool,
    educationProductId: []const u8,
    rainLevel: f32,
    lightningLevel: f32,
    confirmedPlatformLockedContent: bool,
    multiplayerGameIntent: bool,
    lanBroadcastIntent: bool,
    xboxLiveBroadcastSetting: GamePublishSetting,
    platformBroadcastSetting: GamePublishSetting,
    commandsEnabled: bool,
    texturePacksRequired: bool,
    ruleData: GameRulesChangedPacketData,
    experiments: Experiments,
    bonusChestEnabled: bool,
    startWithMapEnabled: bool,
    playerPermissions: PlayerPermissionLevel,
    serverChunkTickRange: i32,
    lockedBehaviorPack: bool,
    lockedResourcePack: bool,
    fromLockedTemplate: bool,
    useMsaGamertagsOnly: bool,
    fromWorldTemplate: bool,
    worldTemplateOptionLocked: bool,
    onlySpawnV1Villagers: bool,
    personaDisabled: bool,
    customSkinsDisabled: bool,
    emoteChatMuted: bool,
    baseGameVersion: []const u8,
    limitedWorldWidth: i32,
    limitedWorldDepth: i32,
    netherType: bool,
    eduSharedUriResource: EduSharedUriResource,
    overrideForceExperimentalGameplay: ?bool,
    chatRestrictionLevel: ChatRestrictionLevel,
    disablePlayerInteractions: bool,
    serverEditorConnectionPolicy: ServerEditorConnectionPolicy,
    allowAnonymousBlockDropsInEditorWorlds: bool,

    pub fn read(stream: *BinaryStream) !LevelSettings {
        const seed = try stream.readU64(.little);
        const spawnSettings = try SpawnSettings.read(stream);
        const generatorType: GeneratorType = @fromBackingInt(try stream.readZigZag());
        const gameType: GameType = @fromBackingInt(try stream.readZigZag());
        const hardcore = try stream.readBool();
        const gameDifficulty: SharedDifficulty = @fromBackingInt(try stream.readZigZag());
        const defaultSpawnBlockPosition = try BlockPos.read(stream);
        const achievementsDisabled = try stream.readBool();
        const editorWorldType: EditorWorldType = @fromBackingInt(try stream.readZigZag());
        const createdInEditor = try stream.readBool();
        const exportedFromEditor = try stream.readBool();
        const editorLevelMigrationVersion: EditorLevelMigrationVersion = @fromBackingInt(try stream.readI8());
        const dayCycleStopTime = try stream.readZigZag();
        const educationEditionOffer: EducationEditionOffer = @fromBackingInt(try stream.readVarUint32());
        const educationFeaturesEnabled = try stream.readBool();
        const educationProductId = try stream.readVarString();
        const rainLevel = try stream.readF32(.little);
        const lightningLevel = try stream.readF32(.little);
        const confirmedPlatformLockedContent = try stream.readBool();
        const multiplayerGameIntent = try stream.readBool();
        const lanBroadcastIntent = try stream.readBool();
        const xboxLiveBroadcastSetting: GamePublishSetting = @fromBackingInt(try stream.readZigZag());
        const platformBroadcastSetting: GamePublishSetting = @fromBackingInt(try stream.readZigZag());
        const commandsEnabled = try stream.readBool();
        const texturePacksRequired = try stream.readBool();
        const ruleData = try GameRulesChangedPacketData.read(stream);
        const experiments = try Experiments.read(stream);
        const bonusChestEnabled = try stream.readBool();
        const startWithMapEnabled = try stream.readBool();
        const playerPermissions: PlayerPermissionLevel = @fromBackingInt(try stream.readI8());
        const serverChunkTickRange = try stream.readI32(.little);
        const lockedBehaviorPack = try stream.readBool();
        const lockedResourcePack = try stream.readBool();
        const fromLockedTemplate = try stream.readBool();
        const useMsaGamertagsOnly = try stream.readBool();
        const fromWorldTemplate = try stream.readBool();
        const worldTemplateOptionLocked = try stream.readBool();
        const onlySpawnV1Villagers = try stream.readBool();
        const personaDisabled = try stream.readBool();
        const customSkinsDisabled = try stream.readBool();
        const emoteChatMuted = try stream.readBool();
        const baseGameVersion = try stream.readVarString();
        const limitedWorldWidth = try stream.readI32(.little);
        const limitedWorldDepth = try stream.readI32(.little);
        const netherType = try stream.readBool();
        const eduSharedUriResource = try EduSharedUriResource.read(stream);
        const hasOverride = try stream.readBool();
        const overrideForceExperimentalGameplay = if (hasOverride) try stream.readBool() else null;
        const chatRestrictionLevel: ChatRestrictionLevel = @fromBackingInt(try stream.readU8());
        const disablePlayerInteractions = try stream.readBool();
        const serverEditorConnectionPolicy: ServerEditorConnectionPolicy = @fromBackingInt(try stream.readZigZag());
        const allowAnonymousBlockDropsInEditorWorlds = try stream.readBool();

        return .{
            .seed = seed,
            .spawnSettings = spawnSettings,
            .generatorType = generatorType,
            .gameType = gameType,
            .hardcore = hardcore,
            .gameDifficulty = gameDifficulty,
            .defaultSpawnBlockPosition = defaultSpawnBlockPosition,
            .achievementsDisabled = achievementsDisabled,
            .editorWorldType = editorWorldType,
            .createdInEditor = createdInEditor,
            .exportedFromEditor = exportedFromEditor,
            .editorLevelMigrationVersion = editorLevelMigrationVersion,
            .dayCycleStopTime = dayCycleStopTime,
            .educationEditionOffer = educationEditionOffer,
            .educationFeaturesEnabled = educationFeaturesEnabled,
            .educationProductId = educationProductId,
            .rainLevel = rainLevel,
            .lightningLevel = lightningLevel,
            .confirmedPlatformLockedContent = confirmedPlatformLockedContent,
            .multiplayerGameIntent = multiplayerGameIntent,
            .lanBroadcastIntent = lanBroadcastIntent,
            .xboxLiveBroadcastSetting = xboxLiveBroadcastSetting,
            .platformBroadcastSetting = platformBroadcastSetting,
            .commandsEnabled = commandsEnabled,
            .texturePacksRequired = texturePacksRequired,
            .ruleData = ruleData,
            .experiments = experiments,
            .bonusChestEnabled = bonusChestEnabled,
            .startWithMapEnabled = startWithMapEnabled,
            .playerPermissions = playerPermissions,
            .serverChunkTickRange = serverChunkTickRange,
            .lockedBehaviorPack = lockedBehaviorPack,
            .lockedResourcePack = lockedResourcePack,
            .fromLockedTemplate = fromLockedTemplate,
            .useMsaGamertagsOnly = useMsaGamertagsOnly,
            .fromWorldTemplate = fromWorldTemplate,
            .worldTemplateOptionLocked = worldTemplateOptionLocked,
            .onlySpawnV1Villagers = onlySpawnV1Villagers,
            .personaDisabled = personaDisabled,
            .customSkinsDisabled = customSkinsDisabled,
            .emoteChatMuted = emoteChatMuted,
            .baseGameVersion = baseGameVersion,
            .limitedWorldWidth = limitedWorldWidth,
            .limitedWorldDepth = limitedWorldDepth,
            .netherType = netherType,
            .eduSharedUriResource = eduSharedUriResource,
            .overrideForceExperimentalGameplay = overrideForceExperimentalGameplay,
            .chatRestrictionLevel = chatRestrictionLevel,
            .disablePlayerInteractions = disablePlayerInteractions,
            .serverEditorConnectionPolicy = serverEditorConnectionPolicy,
            .allowAnonymousBlockDropsInEditorWorlds = allowAnonymousBlockDropsInEditorWorlds,
        };
    }

    pub fn write(self: LevelSettings, stream: *BinaryStream) !void {
        try stream.writeU64(self.seed, .little);
        try self.spawnSettings.write(stream);
        try stream.writeZigZag(@backingInt(self.generatorType));
        try stream.writeZigZag(@backingInt(self.gameType));
        try stream.writeBool(self.hardcore);
        try stream.writeZigZag(@backingInt(self.gameDifficulty));
        try self.defaultSpawnBlockPosition.write(stream);
        try stream.writeBool(self.achievementsDisabled);
        try stream.writeZigZag(@backingInt(self.editorWorldType));
        try stream.writeBool(self.createdInEditor);
        try stream.writeBool(self.exportedFromEditor);
        try stream.writeI8(@backingInt(self.editorLevelMigrationVersion));
        try stream.writeZigZag(self.dayCycleStopTime);
        try stream.writeVarUint32(@backingInt(self.educationEditionOffer));
        try stream.writeBool(self.educationFeaturesEnabled);
        try stream.writeVarString(self.educationProductId);
        try stream.writeF32(self.rainLevel, .little);
        try stream.writeF32(self.lightningLevel, .little);
        try stream.writeBool(self.confirmedPlatformLockedContent);
        try stream.writeBool(self.multiplayerGameIntent);
        try stream.writeBool(self.lanBroadcastIntent);
        try stream.writeZigZag(@backingInt(self.xboxLiveBroadcastSetting));
        try stream.writeZigZag(@backingInt(self.platformBroadcastSetting));
        try stream.writeBool(self.commandsEnabled);
        try stream.writeBool(self.texturePacksRequired);
        try self.ruleData.write(stream);
        try self.experiments.write(stream);
        try stream.writeBool(self.bonusChestEnabled);
        try stream.writeBool(self.startWithMapEnabled);
        try stream.writeI8(@backingInt(self.playerPermissions));
        try stream.writeI32(self.serverChunkTickRange, .little);
        try stream.writeBool(self.lockedBehaviorPack);
        try stream.writeBool(self.lockedResourcePack);
        try stream.writeBool(self.fromLockedTemplate);
        try stream.writeBool(self.useMsaGamertagsOnly);
        try stream.writeBool(self.fromWorldTemplate);
        try stream.writeBool(self.worldTemplateOptionLocked);
        try stream.writeBool(self.onlySpawnV1Villagers);
        try stream.writeBool(self.personaDisabled);
        try stream.writeBool(self.customSkinsDisabled);
        try stream.writeBool(self.emoteChatMuted);
        try stream.writeVarString(self.baseGameVersion);
        try stream.writeI32(self.limitedWorldWidth, .little);
        try stream.writeI32(self.limitedWorldDepth, .little);
        try stream.writeBool(self.netherType);
        try self.eduSharedUriResource.write(stream);
        try stream.writeBool(self.overrideForceExperimentalGameplay != null);
        if (self.overrideForceExperimentalGameplay) |value| try stream.writeBool(value);
        try stream.writeU8(@backingInt(self.chatRestrictionLevel));
        try stream.writeBool(self.disablePlayerInteractions);
        try stream.writeZigZag(@backingInt(self.serverEditorConnectionPolicy));
        try stream.writeBool(self.allowAnonymousBlockDropsInEditorWorlds);
    }
};
