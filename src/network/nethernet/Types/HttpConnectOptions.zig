pub const OfferTransformCallback = *const fn (
    offer: []const u8,
    output: []u8,
    context: ?*anyopaque,
) anyerror![]const u8;

pub const HttpConnectOptions = struct {
    host: []const u8,
    port: u16 = 19132,
    tls: bool = true,
    verifyTls: bool = false,
    sniHost: ?[]const u8 = null,
    clientVersion: ?[]const u8 = null,
    protocolVersion: ?i32 = null,
    platform: ?i32 = null,
    probeCapabilities: bool = false,
    requestTimeoutMs: u32 = 30_000,
    negotiationTimeoutMs: u32 = 20_000,
    maxSdpLength: usize = 64 * 1024,
    transformOffer: ?OfferTransformCallback = null,
    transformContext: ?*anyopaque = null,
};
