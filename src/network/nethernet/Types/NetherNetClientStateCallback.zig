const NetherNetPeerEvent = @import("../enums/NetherNetPeerEvent.zig").NetherNetPeerEvent;

pub const NetherNetClientStateCallback = *const fn (
    event: NetherNetPeerEvent,
    context: ?*anyopaque,
) void;
