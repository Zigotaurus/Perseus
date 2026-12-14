const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const Nbt = @import("../../nbt/root.zig");
const CompoundTag = Nbt.CompoundTag;

pub const ServerBlockProperty = struct {
    blockName: []const u8,
    blockDefinition: CompoundTag = .{},

    pub fn read(stream: *BinaryStream) !ServerBlockProperty {
        const blockName = try stream.readVarString();
        const tag = try Nbt.Tag.read(stream, .Network);
        errdefer tag.deinit(Nbt.Options.Network.allocator);
        if (tag != .Compound) return error.InvalidCompoundTag;
        return .{ .blockName = blockName, .blockDefinition = tag.Compound };
    }

    pub fn write(self: ServerBlockProperty, stream: *BinaryStream) !void {
        try stream.writeVarString(self.blockName);
        try (Nbt.Tag{ .Compound = self.blockDefinition }).write(stream, .Network);
    }

    pub fn deinit(self: *ServerBlockProperty) void {
        self.blockDefinition.deinit(Nbt.Options.Network.allocator);
        self.blockDefinition = .{};
    }
};
