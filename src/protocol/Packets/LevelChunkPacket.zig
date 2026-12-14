const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ChunkPos = @import("../Types/ChunkPos.zig").ChunkPos;
const DimensionType = @import("../Types/DimensionType.zig").DimensionType;
const SubChunkMetadata = @import("../Types/SubChunkMetadata.zig").SubChunkMetadata;

pub const LevelChunkPacket = struct {
    position: ChunkPos,
    dimensionId: DimensionType,
    subChunkCount: u32,
    clientRequestSubChunkLimit: ?i32 = null,
    cacheEnabled: bool,
    cacheMetadata: []const SubChunkMetadata = &.{},
    serializedChunkData: []const u8,
    clientBiomeUpdate: bool,

    pub fn read(stream: *BinaryStream, storage: []SubChunkMetadata) !LevelChunkPacket {
        const position = try ChunkPos.read(stream);
        const dimensionId = try DimensionType.read(stream);
        const subChunkCount = try stream.readVarUint32();
        if (subChunkCount > 64) return error.InvalidSubChunkCount;

        const hasLimit = try stream.readBool();
        const clientRequestSubChunkLimit = if (hasLimit) try stream.readZigZag() else null;
        if (clientRequestSubChunkLimit) |limit| {
            if (limit < -1 or limit > 64) return error.InvalidSubChunkLimit;
        }

        const cacheEnabled = try stream.readBool();
        const count = try stream.readVarUint32();
        if (count > 65 or count > storage.len) return error.TooManySubChunkMetadata;

        const cacheMetadata = storage[0..count];
        for (cacheMetadata) |*metadata| metadata.* = try SubChunkMetadata.read(stream);

        const serializedChunkData = try stream.readVarString();
        const clientBiomeUpdate = try stream.readBool();
        return .{
            .position = position,
            .dimensionId = dimensionId,
            .subChunkCount = subChunkCount,
            .clientRequestSubChunkLimit = clientRequestSubChunkLimit,
            .cacheEnabled = cacheEnabled,
            .cacheMetadata = cacheMetadata,
            .serializedChunkData = serializedChunkData,
            .clientBiomeUpdate = clientBiomeUpdate,
        };
    }

    pub fn write(self: LevelChunkPacket, stream: *BinaryStream) !void {
        if (self.subChunkCount > 64) return error.InvalidSubChunkCount;
        if (self.cacheMetadata.len > 65) return error.TooManySubChunkMetadata;
        if (self.clientRequestSubChunkLimit) |limit| {
            if (limit < -1 or limit > 64) return error.InvalidSubChunkLimit;
        }

        try self.position.write(stream);
        try self.dimensionId.write(stream);
        try stream.writeVarUint32(self.subChunkCount);
        try stream.writeBool(self.clientRequestSubChunkLimit != null);
        if (self.clientRequestSubChunkLimit) |limit| try stream.writeZigZag(limit);
        try stream.writeBool(self.cacheEnabled);
        try stream.writeVarUint32(@intCast(self.cacheMetadata.len));
        for (self.cacheMetadata) |metadata| try metadata.write(stream);
        try stream.writeVarString(self.serializedChunkData);
        try stream.writeBool(self.clientBiomeUpdate);
    }
};
