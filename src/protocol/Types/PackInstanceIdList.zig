const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const PackInstanceId = @import("./PackInstanceId.zig").PackInstanceId;

pub const PackInstanceIdList = struct {
    values: [64]PackInstanceId = undefined,
    count: u8 = 0,

    pub fn read(stream: *BinaryStream) !PackInstanceIdList {
        const count = try stream.readVarUint32();
        if (count > 64) return error.TooManyResourcePacks;

        var list = PackInstanceIdList{};
        for (0..count) |_| try list.append(try PackInstanceId.read(stream));
        return list;
    }

    pub fn write(self: PackInstanceIdList, stream: *BinaryStream) !void {
        if (self.count > 64) return error.TooManyResourcePacks;

        try stream.writeVarUint32(self.count);
        for (self.values[0..self.count]) |value| try value.write(stream);
    }

    pub fn append(self: *PackInstanceIdList, value: PackInstanceId) !void {
        if (self.count == 64) return error.TooManyResourcePacks;

        self.values[self.count] = value;
        self.count += 1;
    }
};
