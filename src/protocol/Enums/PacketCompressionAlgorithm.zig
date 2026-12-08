pub const PacketCompressionAlgorithm = enum(u16) {
    ZLib = 0,
    Snappy = 1,
    None = 65535,
    _,
};
