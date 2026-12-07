const NetherNetDataChannel = @import("../enums/NetherNetDataChannel.zig").NetherNetDataChannel;

pub const NetherNetClientDataCallback = *const fn (
    channel: NetherNetDataChannel,
    data: []const u8,
    context: ?*anyopaque,
) void;
