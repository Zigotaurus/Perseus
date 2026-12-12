const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;

pub const PackIdList = struct {
    ids: [64][]const u8 = undefined,
    count: u8 = 0,

    pub fn read(stream: *BinaryStream) !PackIdList {
        const count = try stream.readVarUint32();
        if (count > 64) return error.TooManyResourcePacks;

        var list = PackIdList{};
        for (0..count) |_| try list.append(try stream.readVarString());
        return list;
    }

    pub fn write(self: PackIdList, stream: *BinaryStream) !void {
        if (self.count > 64) return error.TooManyResourcePacks;

        try stream.writeVarUint32(self.count);
        for (self.ids[0..self.count]) |id| try stream.writeVarString(id);
    }

    pub fn append(self: *PackIdList, id: []const u8) !void {
        if (self.count == 64) return error.TooManyResourcePacks;

        self.ids[self.count] = id;
        self.count += 1;
    }
};
