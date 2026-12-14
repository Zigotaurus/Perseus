const std = @import("std");
const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;
const Tag = @import("./Tag.zig").Tag;

const EndTag = @import("./EndTag.zig").EndTag;
const ByteTag = @import("./ByteTag.zig").ByteTag;
const ShortTag = @import("./ShortTag.zig").ShortTag;
const IntTag = @import("./IntTag.zig").IntTag;
const LongTag = @import("./LongTag.zig").LongTag;
const FloatTag = @import("./FloatTag.zig").FloatTag;
const DoubleTag = @import("./DoubleTag.zig").DoubleTag;
const ByteArrayTag = @import("./ByteArrayTag.zig").ByteArrayTag;
const StringTag = @import("./StringTag.zig").StringTag;
const ListTag = @import("./ListTag.zig").ListTag;
const IntArrayTag = @import("./IntArrayTag.zig").IntArrayTag;
const LongArrayTag = @import("./LongArrayTag.zig").LongArrayTag;

pub const CompoundTag = struct {
    pub const tagType: TagType = .Compound;

    name: []const u8 = "",
    tags: []const Tag = &.{},

    pub fn getTag(self: CompoundTag, name: []const u8) ?Tag {
        for (self.tags) |*tag| {
            if (std.mem.eql(u8, tag.getName(), name)) return tag.*;
        }
        return null;
    }

    pub inline fn get(self: CompoundTag, comptime T: type, name: []const u8) ?T {
        if (T == Tag) {
            return self.getTag(name);
        }
        const expected = switch (T) {
            EndTag => TagType.End,
            ByteTag => TagType.Byte,
            ShortTag => TagType.Short,
            IntTag => TagType.Int,
            LongTag => TagType.Long,
            FloatTag => TagType.Float,
            DoubleTag => TagType.Double,
            ByteArrayTag => TagType.ByteArray,
            StringTag => TagType.String,
            ListTag => TagType.List,
            CompoundTag => TagType.Compound,
            IntArrayTag => TagType.IntArray,
            LongArrayTag => TagType.LongArray,
            else => @compileError("expected an NBT tag type"),
        };
        const fieldName = @tagName(expected);
        for (self.tags) |*tag| {
            if (std.meta.activeTag(tag.*) == expected) {
                const payload = @field(tag.*, fieldName);
                const tagName: []const u8 = if (T == EndTag) "" else payload.name;
                if (std.mem.eql(u8, tagName, name)) return payload;
            }
        }
        return null;
    }

    pub fn contains(self: CompoundTag, name: []const u8) bool {
        for (self.tags) |*tag| {
            if (std.mem.eql(u8, tag.getName(), name)) return true;
        }
        return false;
    }

    pub fn isSame(self: CompoundTag, other: CompoundTag) bool {
        if (self.tags.len != other.tags.len) return false;
        for (self.tags, other.tags) |*left, *right| {
            if (!std.mem.eql(u8, left.getName(), right.getName()) or !left.eql(right.*)) return false;
        }
        return true;
    }

    pub fn read(stream: *BinaryStream, options: Options) !CompoundTag {
        var state = Tag.ReadState.init(options);
        return readWithState(stream, options, &state);
    }

    pub fn readWithState(stream: *BinaryStream, options: Options, state: *Tag.ReadState) anyerror!CompoundTag {
        try state.enterContainer();
        defer state.leaveContainer();

        var tags: []Tag = &.{};
        var count: usize = 0;
        errdefer {
            for (tags[0..count]) |item| item.deinit(options.allocator);
            if (tags.len != 0) options.allocator.free(tags);
        }

        while (true) {
            const kind = try TagType.fromByte(try stream.readU8());
            if (kind == .End) break;

            const name: []const u8 = if (options.hasName) blk: {
                const s = (try StringTag.read(stream, options)).value;
                if (s.len > std.math.maxInt(u16)) return error.StringTooLong;
                break :blk s;
            } else "";

            var tag = try Tag.readPayloadWithState(kind, stream, options, state);
            errdefer tag.deinit(options.allocator);
            tag.setName(name);

            if (count == tags.len) {
                tags = try options.allocator.realloc(tags, if (tags.len == 0) 8 else tags.len * 2);
            }
            tags[count] = tag;
            count += 1;
        }

        if (count == 0) return .{ .tags = &.{} };
        return .{ .tags = try options.allocator.realloc(tags, count) };
    }

    pub fn deinit(self: CompoundTag, allocator: std.mem.Allocator) void {
        if (self.tags.len != 0) {
            for (self.tags) |item| item.deinit(allocator);
            allocator.free(self.tags);
        }
    }

    pub fn write(self: CompoundTag, stream: *BinaryStream, options: Options) anyerror!void {
        for (self.tags) |*tag| {
            const kind = tag.getType();
            if (kind == .End) return error.InvalidTagType;
            try stream.writeU8(kind.toByte());
            if (options.hasName) {
                const name = tag.getName();
                if (options.stringLengthVarInt) {
                    if (name.len > 16 * 1024 * 1024) return error.StringTooLong;
                    try stream.writeVarString(name);
                } else {
                    try stream.writeString16(name, options.endian);
                }
            }
            try tag.writePayload(stream, options);
        }
        try stream.writeU8(TagType.End.toByte());
    }

    pub fn getPayloadSize(self: CompoundTag, options: Options) anyerror!usize {
        var size: usize = @sizeOf(u8);
        for (self.tags) |*tag| {
            if (tag.getType() == .End) return error.InvalidTagType;
            const nameSize: usize = if (options.hasName) blk: {
                const name = tag.getName();
                const maximum: usize = if (options.stringLengthVarInt) 16 * 1024 * 1024 else std.math.maxInt(u16);
                if (name.len > maximum) return error.StringTooLong;
                const prefix: usize = if (options.stringLengthVarInt) BinaryStream.sizeOfVarInt(@as(u32, @intCast(name.len))) else @sizeOf(u16);
                break :blk prefix + name.len;
            } else 0;
            size += @sizeOf(u8) + nameSize + (try tag.getPayloadSize(options));
        }
        return size;
    }
};
