const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ExperimentToggle = @import("./ExperimentToggle.zig").ExperimentToggle;

pub const Experiments = struct {
    toggles: [64]ExperimentToggle = undefined,
    count: u8 = 0,
    everToggled: bool = false,

    pub fn read(stream: *BinaryStream) !Experiments {
        const count = try stream.readU32(.little);
        if (count > 64) return error.TooManyExperiments;

        var toggles: [64]ExperimentToggle = undefined;
        for (0..count) |i| toggles[i] = try ExperimentToggle.read(stream);

        const everToggled = try stream.readBool();
        return .{ .toggles = toggles, .count = @intCast(count), .everToggled = everToggled };
    }

    pub fn write(self: Experiments, stream: *BinaryStream) !void {
        if (self.count > 64) return error.TooManyExperiments;

        try stream.writeU32(self.count, .little);
        for (self.toggles[0..self.count]) |toggle| try toggle.write(stream);
        try stream.writeBool(self.everToggled);
    }

    pub fn append(self: *Experiments, toggle: ExperimentToggle) !void {
        if (self.count == 64) return error.TooManyExperiments;

        self.toggles[self.count] = toggle;
        self.count += 1;
    }
};
