const std = @import("std");

pub const TlsBuffers = struct {
    inBuf: [std.crypto.tls.Client.min_buffer_len]u8 = undefined,
    outBuf: [std.crypto.tls.Client.min_buffer_len]u8 = undefined,
    tlsReadBuf: [std.crypto.tls.Client.min_buffer_len]u8 = undefined,
    tlsWriteBuf: [std.crypto.tls.Client.min_buffer_len]u8 = undefined,
};
