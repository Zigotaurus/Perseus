const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const GameRule = @import("./GameRule.zig").GameRule;

pub const GameRulesChangedPacketData = struct {
    rules: [64]GameRule = undefined,
    count: u8 = 0,

    pub fn read(stream: *BinaryStream) !GameRulesChangedPacketData {
        const count = try stream.readVarUint32();
        if (count > 64) return error.TooManyGameRules;

        var rules: [64]GameRule = undefined;
        for (0..count) |i| rules[i] = try GameRule.read(stream);
        return .{ .rules = rules, .count = @intCast(count) };
    }

    pub fn write(self: GameRulesChangedPacketData, stream: *BinaryStream) !void {
        if (self.count > 64) return error.TooManyGameRules;

        try stream.writeVarUint32(self.count);
        for (self.rules[0..self.count]) |rule| try rule.write(stream);
    }

    pub fn append(self: *GameRulesChangedPacketData, rule: GameRule) !void {
        if (self.count == 64) return error.TooManyGameRules;

        self.rules[self.count] = rule;
        self.count += 1;
    }
};
