const std = @import("std");

const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ResourcePackResponse = @import("../Enums/ResourcePackResponse.zig").ResourcePackResponse;
const PackIdList = @import("./PackIdList.zig").PackIdList;

pub const ResourcePackClientResponse = union(ResourcePackResponse) {
    Cancel,
    Downloading: PackIdList,
    DownloadingFinished,
    ResourcePackStackFinished,

    pub fn read(stream: *BinaryStream) !ResourcePackClientResponse {
        const index = try stream.readVarUint32();
        if (index >= @as(u32, @backingInt(ResourcePackResponse.ResourcePackStackFinished))) return error.InvalidResourcePackResponse;
        const tag: ResourcePackResponse = @fromBackingInt(@as(u8, @intCast(index + 1)));

        const name = try stream.readVarString();
        if (!std.ascii.eqlIgnoreCase(name, @tagName(tag))) return error.InvalidResourcePackResponse;

        switch (tag) {
            .Cancel => return .Cancel,
            .DownloadingFinished => return .DownloadingFinished,
            .ResourcePackStackFinished => return .ResourcePackStackFinished,
            .Downloading => return .{ .Downloading = try PackIdList.read(stream) },
        }
    }

    pub fn write(self: ResourcePackClientResponse, stream: *BinaryStream) !void {
        const tag = std.meta.activeTag(self);
        try stream.writeVarUint32(@backingInt(tag) - 1);
        try stream.writeVarString(@tagName(tag));
        switch (self) {
            .Downloading => |packIds| try packIds.write(stream),
            else => {},
        }
    }
};
