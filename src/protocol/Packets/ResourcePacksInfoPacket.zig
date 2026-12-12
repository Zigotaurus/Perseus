const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const PackIdVersion = @import("../Types/PackIdVersion.zig").PackIdVersion;
const PackInfoData = @import("../Types/PackInfoData.zig").PackInfoData;

pub const ResourcePacksInfoPacket = struct {
    resourcePackRequired: bool,
    hasAddonPacks: bool,
    hasScripts: bool,
    forceDisableVibrantVisuals: bool,
    worldTemplateIdAndVersion: PackIdVersion,
    resourcePacks: [64]PackInfoData = undefined,
    resourcePackCount: u8 = 0,

    pub fn read(stream: *BinaryStream) !ResourcePacksInfoPacket {
        const resourcePackRequired = try stream.readBool();
        const hasAddonPacks = try stream.readBool();
        const hasScripts = try stream.readBool();
        const forceDisableVibrantVisuals = try stream.readBool();
        const worldTemplateIdAndVersion = try PackIdVersion.read(stream);
        const count = try stream.readVarUint32();
        if (count > 64) return error.TooManyResourcePacks;

        var packs: [64]PackInfoData = undefined;
        for (0..count) |i| packs[i] = try PackInfoData.read(stream);

        return .{
            .resourcePackRequired = resourcePackRequired,
            .hasAddonPacks = hasAddonPacks,
            .hasScripts = hasScripts,
            .forceDisableVibrantVisuals = forceDisableVibrantVisuals,
            .worldTemplateIdAndVersion = worldTemplateIdAndVersion,
            .resourcePacks = packs,
            .resourcePackCount = @intCast(count),
        };
    }

    pub fn write(self: ResourcePacksInfoPacket, stream: *BinaryStream) !void {
        if (self.resourcePackCount > 64) return error.TooManyResourcePacks;

        try stream.writeBool(self.resourcePackRequired);
        try stream.writeBool(self.hasAddonPacks);
        try stream.writeBool(self.hasScripts);
        try stream.writeBool(self.forceDisableVibrantVisuals);
        try self.worldTemplateIdAndVersion.write(stream);
        try stream.writeVarUint32(self.resourcePackCount);
        for (self.resourcePacks[0..self.resourcePackCount]) |pack| try pack.write(stream);
    }
};
