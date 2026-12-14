const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ClientStoreEntryPointConfiguration = @import("./ClientStoreEntryPointConfiguration.zig").ClientStoreEntryPointConfiguration;
const GatheringConfigurationJoinInfo = @import("./GatheringConfigurationJoinInfo.zig").GatheringConfigurationJoinInfo;
const ManagedChatJoinInfo = @import("./ManagedChatJoinInfo.zig").ManagedChatJoinInfo;
const PresenceConfiguration = @import("./PresenceConfiguration.zig").PresenceConfiguration;

pub const ServerConfigurationJoinInfo = struct {
    gathering: ?GatheringConfigurationJoinInfo = null,
    clientStoreEntryPoint: ?ClientStoreEntryPointConfiguration = null,
    presence: ?PresenceConfiguration = null,
    managedChat: ?ManagedChatJoinInfo = null,

    pub fn read(stream: *BinaryStream) !ServerConfigurationJoinInfo {
        const gathering = if (try stream.readBool()) try GatheringConfigurationJoinInfo.read(stream) else null;
        const clientStoreEntryPoint = if (try stream.readBool()) try ClientStoreEntryPointConfiguration.read(stream) else null;
        const presence = if (try stream.readBool()) try PresenceConfiguration.read(stream) else null;
        const managedChat = if (try stream.readBool()) try ManagedChatJoinInfo.read(stream) else null;
        return .{
            .gathering = gathering,
            .clientStoreEntryPoint = clientStoreEntryPoint,
            .presence = presence,
            .managedChat = managedChat,
        };
    }

    pub fn write(self: ServerConfigurationJoinInfo, stream: *BinaryStream) !void {
        try stream.writeBool(self.gathering != null);
        if (self.gathering) |value| try value.write(stream);
        try stream.writeBool(self.clientStoreEntryPoint != null);
        if (self.clientStoreEntryPoint) |value| try value.write(stream);
        try stream.writeBool(self.presence != null);
        if (self.presence) |value| try value.write(stream);
        try stream.writeBool(self.managedChat != null);
        if (self.managedChat) |value| try value.write(stream);
    }
};
