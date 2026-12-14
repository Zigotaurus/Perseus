const std = @import("std");
const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;
const IntTag = @import("./IntTag.zig").IntTag;
const Tag = @import("./Tag.zig").Tag;

pub const ListTag = struct {
    pub const tagType: TagType = .List;

    name: []const u8 = "",
    elementType: TagType = .End,
    value: []const Tag = &.{},

    pub fn isSame(self: ListTag, other: ListTag) bool {
        const leftType = if (self.value.len == 0) self.elementType else self.value[0].getType();
        const rightType = if (other.value.len == 0) other.elementType else other.value[0].getType();
        if (leftType != rightType or self.value.len != other.value.len) return false;
        for (self.value, other.value) |*a, *b| {
            if (!a.eql(b.*)) return false;
        }
        return true;
    }

    pub fn read(stream: *BinaryStream, options: Options) !ListTag {
        var state = Tag.ReadState.init(options);
        return readWithState(stream, options, &state);
    }

    pub fn readWithState(stream: *BinaryStream, options: Options, state: *Tag.ReadState) anyerror!ListTag {
        const elementType = try TagType.fromByte(try stream.readU8());
        const raw = (try IntTag.read(stream, options)).value;
        if (raw < 0) return error.InvalidLength;
        const count: usize = @intCast(raw);
        try state.checkListLength(count);
        if (elementType == .End and count != 0) return error.InvalidListElementType;
        if (count == 0) return .{ .elementType = elementType, .value = &.{} };

        if (count > stream.bytes.len - stream.offset) return error.EndOfStream;
        try state.enterContainer();
        defer state.leaveContainer();

        const items = try options.allocator.alloc(Tag, count);
        var filled: usize = 0;
        errdefer {
            for (items[0..filled]) |item| item.deinit(options.allocator);
            options.allocator.free(items);
        }

        for (0..count) |i| {
            items[i] = try Tag.readPayloadWithState(elementType, stream, options, state);
            filled = i + 1;
        }
        return .{ .elementType = elementType, .value = items };
    }

    pub fn deinit(self: ListTag, allocator: std.mem.Allocator) void {
        if (self.value.len != 0) {
            for (self.value) |item| item.deinit(allocator);
            allocator.free(self.value);
        }
    }

    pub fn write(self: ListTag, stream: *BinaryStream, options: Options) anyerror!void {
        if (self.value.len > 16 * 1024 * 1024) return error.InvalidLength;
        const elementType = if (self.value.len == 0) self.elementType else self.value[0].getType();
        if (elementType == .End and self.value.len != 0) return error.InvalidListElementType;

        for (self.value) |*item| {
            if (item.getType() != elementType) return error.TypeMismatch;
        }

        try stream.writeU8(elementType.toByte());
        if (options.varInt) try stream.writeZigZag(@intCast(self.value.len)) else try stream.writeI32(@intCast(self.value.len), options.endian);
        for (self.value) |*item| {
            try item.writePayload(stream, options);
        }
    }

    pub fn getPayloadSize(self: ListTag, options: Options) anyerror!usize {
        if (self.value.len > 16 * 1024 * 1024) return error.InvalidLength;
        const lenSize: usize = if (options.varInt) BinaryStream.sizeOfVarInt(@as(i32, @intCast(self.value.len))) else @sizeOf(i32);
        var size = @sizeOf(u8) + lenSize;
        for (self.value) |*item| size += try item.getPayloadSize(options);
        return size;
    }
};
