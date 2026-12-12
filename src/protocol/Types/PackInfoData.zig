const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ContentIdentity = @import("./ContentIdentity.zig").ContentIdentity;
const PackIdVersion = @import("./PackIdVersion.zig").PackIdVersion;

pub const PackInfoData = struct {
    idVersion: PackIdVersion,
    size: u64,
    contentKey: []const u8 = "",
    subpackName: []const u8 = "",
    contentIdentity: ContentIdentity = .{},
    hasScripts: bool = false,
    isAddonPack: bool = false,
    isRayTracingCapable: bool = false,
    cdnUrl: []const u8 = "",

    pub fn read(stream: *BinaryStream) !PackInfoData {
        const idVersion = try PackIdVersion.read(stream);
        const size = try stream.readU64(.little);
        const contentKey = try stream.readVarString();
        const subpackName = try stream.readVarString();
        const contentIdentity = try ContentIdentity.read(stream);
        const hasScripts = try stream.readBool();
        const isAddonPack = try stream.readBool();
        const isRayTracingCapable = try stream.readBool();
        const cdnUrl = try stream.readVarString();
        return .{
            .idVersion = idVersion,
            .size = size,
            .contentKey = contentKey,
            .subpackName = subpackName,
            .contentIdentity = contentIdentity,
            .hasScripts = hasScripts,
            .isAddonPack = isAddonPack,
            .isRayTracingCapable = isRayTracingCapable,
            .cdnUrl = cdnUrl,
        };
    }

    pub fn write(self: PackInfoData, stream: *BinaryStream) !void {
        try self.idVersion.write(stream);
        try stream.writeU64(self.size, .little);
        try stream.writeVarString(self.contentKey);
        try stream.writeVarString(self.subpackName);
        try self.contentIdentity.write(stream);
        try stream.writeBool(self.hasScripts);
        try stream.writeBool(self.isAddonPack);
        try stream.writeBool(self.isRayTracingCapable);
        try stream.writeVarString(self.cdnUrl);
    }
};
