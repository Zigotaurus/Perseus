const std = @import("std");
const BinaryStream = @import("../binarystream/root.zig").BinaryStream;
const TagType = @import("./Enums/TagType.zig").TagType;
const Options = @import("./Types/Options.zig").Options;
const Tag = @import("./Tags/Tag.zig").Tag;
const CompoundTag = @import("./Tags/CompoundTag.zig").CompoundTag;
const ListTag = @import("./Tags/ListTag.zig").ListTag;

pub const Nbt = struct {
    root: Tag = .{ .Compound = .{} },
    allocator: std.mem.Allocator = std.heap.smp_allocator,

    pub fn rootType(self: Nbt) TagType {
        return self.root.getType();
    }

    pub fn rootName(self: Nbt) []const u8 {
        return self.root.getName();
    }

    pub fn asCompound(self: Nbt) ?CompoundTag {
        return if (self.root == .Compound) self.root.Compound else null;
    }

    pub fn asList(self: Nbt) ?ListTag {
        return if (self.root == .List) self.root.List else null;
    }

    pub fn eqlTag(self: Nbt, expected: Tag) bool {
        return self.root.eql(expected);
    }

    pub fn deinit(self: *Nbt) void {
        self.root.deinit(self.allocator);
        self.root = .{ .Compound = .{} };
    }

    pub fn read(stream: *BinaryStream, options: Options) !Nbt {
        return .{
            .root = try Tag.read(stream, options),
            .allocator = options.allocator,
        };
    }

    pub fn write(stream: *BinaryStream, value: anytype, options: Options) !void {
        const T = @TypeOf(value);
        if (T == Nbt or T == *const Nbt or T == *Nbt) {
            return value.root.write(stream, options);
        } else if (T == Tag) {
            return value.write(stream, options);
        } else {
            @compileError("Nbt.write expects Nbt or Tag");
        }
    }
};
