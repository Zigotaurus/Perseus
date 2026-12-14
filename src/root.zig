pub const Network = @import("./network/root.zig");

pub const BinaryStream = @import("./binarystream/root.zig").BinaryStream;
pub const BinaryStreamError = @import("./binarystream/root.zig").BinaryStreamError;
pub const Nbt = @import("./nbt/root.zig");
pub const Protocol = @import("./protocol/root.zig");

test {
    _ = Network;
    _ = Nbt;
    _ = Protocol;
}
