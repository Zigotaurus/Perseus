const std = @import("std");

const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const ResourcePackClientResponse = @import("../Types/ResourcePackClientResponse.zig").ResourcePackClientResponse;

pub const ResourcePackClientResponsePacket = struct {
    response: ResourcePackClientResponse,

    pub fn read(stream: *BinaryStream, allocator: std.mem.Allocator) !ResourcePackClientResponsePacket {
        return .{ .response = try ResourcePackClientResponse.read(stream, allocator) };
    }

    pub fn write(self: ResourcePackClientResponsePacket, stream: *BinaryStream) !void {
        try self.response.write(stream);
    }

    pub fn deinit(self: *ResourcePackClientResponsePacket, allocator: std.mem.Allocator) void {
        self.response.deinit(allocator);
        self.* = undefined;
    }
};
