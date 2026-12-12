const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const PackType = @import("../Enums/PackType.zig").PackType;

pub const ResourcePackDataInfoPacket = struct {
    resourceName: []const u8,
    chunkSize: u32,
    chunkCount: u32,
    fileSize: u64,
    fileHash: []const u8,
    premiumPack: bool,
    packType: PackType,

    pub fn read(stream: *BinaryStream) !ResourcePackDataInfoPacket {
        const resourceName = try stream.readVarString();
        const chunkSize = try stream.readU32(.little);
        const chunkCount = try stream.readU32(.little);
        const fileSize = try stream.readU64(.little);
        const fileHash = try stream.readVarString();
        const premiumPack = try stream.readBool();
        const packType: PackType = @fromBackingInt(try stream.readU8());
        return .{
            .resourceName = resourceName,
            .chunkSize = chunkSize,
            .chunkCount = chunkCount,
            .fileSize = fileSize,
            .fileHash = fileHash,
            .premiumPack = premiumPack,
            .packType = packType,
        };
    }

    pub fn write(self: ResourcePackDataInfoPacket, stream: *BinaryStream) !void {
        try stream.writeVarString(self.resourceName);
        try stream.writeU32(self.chunkSize, .little);
        try stream.writeU32(self.chunkCount, .little);
        try stream.writeU64(self.fileSize, .little);
        try stream.writeVarString(self.fileHash);
        try stream.writeBool(self.premiumPack);
        try stream.writeU8(@backingInt(self.packType));
    }
};
