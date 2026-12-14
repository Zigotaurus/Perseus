const std = @import("std");
const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const TagType = @import("../Enums/TagType.zig").TagType;
const Options = @import("../Types/Options.zig").Options;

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
const CompoundTag = @import("./CompoundTag.zig").CompoundTag;
const IntArrayTag = @import("./IntArrayTag.zig").IntArrayTag;
const LongArrayTag = @import("./LongArrayTag.zig").LongArrayTag;

pub const Tag = union(TagType) {
    End: EndTag,
    Byte: ByteTag,
    Short: ShortTag,
    Int: IntTag,
    Long: LongTag,
    Float: FloatTag,
    Double: DoubleTag,
    ByteArray: ByteArrayTag,
    String: StringTag,
    List: ListTag,
    Compound: CompoundTag,
    IntArray: IntArrayTag,
    LongArray: LongArrayTag,

    pub const ReadState = struct {
        depth: usize = 0,
        maxDepth: usize = std.math.maxInt(usize),
        tagsLeft: usize = std.math.maxInt(usize),
        maxListLen: usize = std.math.maxInt(usize),
        arrayElemsLeft: usize = std.math.maxInt(usize),

        pub fn init(options: Options) ReadState {
            if (options.limits) |l| {
                return .{
                    .maxDepth = l.maximumDepth,
                    .tagsLeft = l.maximumTags,
                    .maxListLen = l.maximumListLength,
                    .arrayElemsLeft = l.maximumArrayElements,
                };
            }
            return .{};
        }

        pub fn consumeTag(self: *ReadState) !void {
            if (self.tagsLeft == 0) return error.MaxTagsExceeded;
            self.tagsLeft -= 1;
        }

        pub fn enterContainer(self: *ReadState) !void {
            if (self.depth >= self.maxDepth) return error.MaxDepthExceeded;
            self.depth += 1;
        }

        pub fn leaveContainer(self: *ReadState) void {
            self.depth -= 1;
        }

        pub fn checkListLength(self: *const ReadState, count: usize) !void {
            if (count > self.maxListLen) return error.MaxListLengthExceeded;
        }

        pub fn consumeArrayElements(self: *ReadState, count: usize) !void {
            if (count > self.arrayElemsLeft) return error.MaxArrayElementsExceeded;
            self.arrayElemsLeft -= count;
        }
    };

    pub inline fn getType(self: Tag) TagType {
        return std.meta.activeTag(self);
    }

    pub inline fn getName(self: Tag) []const u8 {
        return switch (self) {
            .End => "",
            inline else => |t| t.name,
        };
    }

    pub inline fn setName(self: *Tag, name: []const u8) void {
        switch (self.*) {
            .End => {},
            inline else => |*t| t.name = name,
        }
    }

    pub fn read(stream: *BinaryStream, options: Options) !Tag {
        var state = ReadState.init(options);
        const tagType = try TagType.fromByte(try stream.readU8());
        if (tagType == .End) {
            if (state.maxDepth == 0) return error.MaxDepthExceeded;
            try state.consumeTag();
            return .{ .End = .{} };
        }
        const name: []const u8 = if (options.hasName) blk: {
            const s = (try StringTag.read(stream, options)).value;
            if (s.len > std.math.maxInt(u16)) return error.StringTooLong;
            break :blk s;
        } else "";
        var tag = try readPayloadWithState(tagType, stream, options, &state);
        tag.setName(name);
        return tag;
    }

    pub fn readPayload(tagType: TagType, stream: *BinaryStream, options: Options) anyerror!Tag {
        var state = ReadState.init(options);
        return readPayloadWithState(tagType, stream, options, &state);
    }

    pub fn readPayloadWithState(tagType: TagType, stream: *BinaryStream, options: Options, state: *ReadState) anyerror!Tag {
        if (state.depth >= state.maxDepth) return error.MaxDepthExceeded;
        try state.consumeTag();
        return switch (tagType) {
            .End => .{ .End = try EndTag.read(stream, options) },
            .Byte => .{ .Byte = try ByteTag.read(stream, options) },
            .Short => .{ .Short = try ShortTag.read(stream, options) },
            .Int => .{ .Int = try IntTag.read(stream, options) },
            .Long => .{ .Long = try LongTag.read(stream, options) },
            .Float => .{ .Float = try FloatTag.read(stream, options) },
            .Double => .{ .Double = try DoubleTag.read(stream, options) },
            .ByteArray => blk: {
                const t = try ByteArrayTag.read(stream, options);
                try state.consumeArrayElements(t.value.len);
                break :blk .{ .ByteArray = t };
            },
            .String => .{ .String = try StringTag.read(stream, options) },
            .List => .{ .List = try ListTag.readWithState(stream, options, state) },
            .Compound => .{ .Compound = try CompoundTag.readWithState(stream, options, state) },
            .IntArray => blk: {
                const t = try IntArrayTag.read(stream, options);
                errdefer t.deinit(options.allocator);
                try state.consumeArrayElements(t.value.len);
                break :blk .{ .IntArray = t };
            },
            .LongArray => blk: {
                const t = try LongArrayTag.read(stream, options);
                errdefer t.deinit(options.allocator);
                try state.consumeArrayElements(t.value.len);
                break :blk .{ .LongArray = t };
            },
        };
    }

    pub fn deinit(self: Tag, allocator: std.mem.Allocator) void {
        switch (self) {
            .List => |t| t.deinit(allocator),
            .Compound => |t| t.deinit(allocator),
            .IntArray => |t| t.deinit(allocator),
            .LongArray => |t| t.deinit(allocator),
            else => {},
        }
    }

    pub fn write(self: Tag, stream: *BinaryStream, options: Options) !void {
        const tagType = self.getType();
        try stream.writeU8(tagType.toByte());
        if (tagType == .End) return;
        if (options.hasName) {
            const name = self.getName();
            if (options.stringLengthVarInt) {
                if (name.len > 16 * 1024 * 1024) return error.StringTooLong;
                try stream.writeVarString(name);
            } else {
                try stream.writeString16(name, options.endian);
            }
        }
        try self.writePayload(stream, options);
    }

    pub fn writePayload(self: Tag, stream: *BinaryStream, options: Options) anyerror!void {
        switch (self) {
            inline else => |t| try t.write(stream, options),
        }
    }

    pub fn getSize(self: Tag, options: Options) !usize {
        if (self == .End) return @sizeOf(u8);
        const nameSize: usize = if (options.hasName) blk: {
            const name = self.getName();
            const maximum: usize = if (options.stringLengthVarInt) 16 * 1024 * 1024 else std.math.maxInt(u16);
            if (name.len > maximum) return error.StringTooLong;
            const prefix: usize = if (options.stringLengthVarInt) BinaryStream.sizeOfVarInt(@as(u32, @intCast(name.len))) else @sizeOf(u16);
            break :blk prefix + name.len;
        } else 0;
        return @sizeOf(u8) + nameSize + (try self.getPayloadSize(options));
    }

    pub fn getPayloadSize(self: Tag, options: Options) anyerror!usize {
        return switch (self) {
            inline else => |t| try t.getPayloadSize(options),
        };
    }

    pub fn eql(self: Tag, other: Tag) bool {
        if (self.getType() != other.getType()) return false;
        return switch (self) {
            .End => true,
            .Byte => |v| v.value == other.Byte.value,
            .Short => |v| v.value == other.Short.value,
            .Int => |v| v.value == other.Int.value,
            .Long => |v| v.value == other.Long.value,
            .Float => |v| @as(u32, @bitCast(v.value)) == @as(u32, @bitCast(other.Float.value)),
            .Double => |v| @as(u64, @bitCast(v.value)) == @as(u64, @bitCast(other.Double.value)),
            .ByteArray => |v| std.mem.eql(u8, v.value, other.ByteArray.value),
            .String => |v| std.mem.eql(u8, v.value, other.String.value),
            .List => |v| v.isSame(other.List),
            .Compound => |v| v.isSame(other.Compound),
            .IntArray => |v| std.mem.eql(i32, v.value, other.IntArray.value),
            .LongArray => |v| std.mem.eql(i64, v.value, other.LongArray.value),
        };
    }
};
