const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const SpawnBiomeType = @import("../Enums/SpawnBiomeType.zig").SpawnBiomeType;

pub const SpawnSettings = struct {
    biomeType: SpawnBiomeType,
    userDefinedBiomeName: []const u8,
    dimension: i32,

    pub fn read(stream: *BinaryStream) !SpawnSettings {
        const biomeType: SpawnBiomeType = @fromBackingInt(try stream.readI16(.little));
        const userDefinedBiomeName = try stream.readVarString();
        const dimension = try stream.readZigZag();
        return .{ .biomeType = biomeType, .userDefinedBiomeName = userDefinedBiomeName, .dimension = dimension };
    }

    pub fn write(self: SpawnSettings, stream: *BinaryStream) !void {
        try stream.writeI16(@backingInt(self.biomeType), .little);
        try stream.writeVarString(self.userDefinedBiomeName);
        try stream.writeZigZag(self.dimension);
    }
};
