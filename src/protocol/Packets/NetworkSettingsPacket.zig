const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const PacketCompressionAlgorithm = @import("../Enums/PacketCompressionAlgorithm.zig").PacketCompressionAlgorithm;
const SctpRecoveryProfile = @import("../Enums/SctpRecoveryProfile.zig").SctpRecoveryProfile;

pub const NetworkSettingsPacket = struct {
    compressionThreshold: u16,
    compressionAlgorithm: PacketCompressionAlgorithm,
    clientThrottleEnabled: bool,
    clientThrottleThreshold: u8,
    clientThrottleScalar: f32,
    sctpRecoveryProfile: SctpRecoveryProfile,

    pub fn read(stream: *BinaryStream) !NetworkSettingsPacket {
        const compressionThreshold = try stream.readU16(.little);
        const compressionAlgorithm: PacketCompressionAlgorithm = @fromBackingInt(try stream.readU16(.little));
        const clientThrottleEnabled = try stream.readBool();
        const clientThrottleThreshold = try stream.readU8();
        const clientThrottleScalar = try stream.readF32(.little);
        const sctpRecoveryProfile: SctpRecoveryProfile = @fromBackingInt(try stream.readU8());

        return .{
            .compressionThreshold = compressionThreshold,
            .compressionAlgorithm = compressionAlgorithm,
            .clientThrottleEnabled = clientThrottleEnabled,
            .clientThrottleThreshold = clientThrottleThreshold,
            .clientThrottleScalar = clientThrottleScalar,
            .sctpRecoveryProfile = sctpRecoveryProfile,
        };
    }

    pub fn write(self: NetworkSettingsPacket, stream: *BinaryStream) !void {
        try stream.writeU16(self.compressionThreshold, .little);
        try stream.writeU16(@backingInt(self.compressionAlgorithm), .little);
        try stream.writeBool(self.clientThrottleEnabled);
        try stream.writeU8(self.clientThrottleThreshold);
        try stream.writeF32(self.clientThrottleScalar, .little);
        try stream.writeU8(@backingInt(self.sctpRecoveryProfile));
    }
};
