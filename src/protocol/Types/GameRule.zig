const std = @import("std");

const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const GameRuleType = @import("../Enums/GameRuleType.zig").GameRuleType;

pub const GameRule = struct {
    name: []const u8,
    canBeModified: bool,
    value: Value,

    pub const Value = union(GameRuleType) {
        Null: void,
        Bool: bool,
        Int32: i32,
        Float: f32,
    };

    pub fn read(stream: *BinaryStream) !GameRule {
        const name = try stream.readVarString();
        const canBeModified = try stream.readBool();
        const kind: GameRuleType = @fromBackingInt(try stream.readVarUint32());
        const value: Value = switch (kind) {
            .Null => .{ .Null = {} },
            .Bool => .{ .Bool = try stream.readBool() },
            .Int32 => .{ .Int32 = try stream.readI32(.little) },
            .Float => .{ .Float = try stream.readF32(.little) },
            else => return error.UnsupportedGameRuleType,
        };
        return .{ .name = name, .canBeModified = canBeModified, .value = value };
    }

    pub fn write(self: GameRule, stream: *BinaryStream) !void {
        try stream.writeVarString(self.name);
        try stream.writeBool(self.canBeModified);
        try stream.writeVarUint32(@backingInt(std.meta.activeTag(self.value)));
        switch (self.value) {
            .Null => {},
            .Bool => |value| try stream.writeBool(value),
            .Int32 => |value| try stream.writeI32(value, .little),
            .Float => |value| try stream.writeF32(value, .little),
        }
    }
};
