const std = @import("std");
const BinaryStream = @import("../binarystream/root.zig").BinaryStream;

pub const Nbt = @import("./Nbt.zig").Nbt;
pub const read = Nbt.read;
pub const write = Nbt.write;

pub const Enums = struct {
    pub const TagType = @import("./Enums/TagType.zig").TagType;
};

pub const Types = struct {
    pub const Options = @import("./Types/Options.zig").Options;
    pub const NbtReadLimits = @import("./Types/NbtReadLimits.zig").NbtReadLimits;
};

pub const Tags = struct {
    pub const Tag = @import("./Tags/Tag.zig").Tag;
    pub const EndTag = @import("./Tags/EndTag.zig").EndTag;
    pub const ByteTag = @import("./Tags/ByteTag.zig").ByteTag;
    pub const ShortTag = @import("./Tags/ShortTag.zig").ShortTag;
    pub const IntTag = @import("./Tags/IntTag.zig").IntTag;
    pub const LongTag = @import("./Tags/LongTag.zig").LongTag;
    pub const FloatTag = @import("./Tags/FloatTag.zig").FloatTag;
    pub const DoubleTag = @import("./Tags/DoubleTag.zig").DoubleTag;
    pub const ByteArrayTag = @import("./Tags/ByteArrayTag.zig").ByteArrayTag;
    pub const StringTag = @import("./Tags/StringTag.zig").StringTag;
    pub const ListTag = @import("./Tags/ListTag.zig").ListTag;
    pub const CompoundTag = @import("./Tags/CompoundTag.zig").CompoundTag;
    pub const IntArrayTag = @import("./Tags/IntArrayTag.zig").IntArrayTag;
    pub const LongArrayTag = @import("./Tags/LongArrayTag.zig").LongArrayTag;
};

pub const TagType = Enums.TagType;
pub const Options = Types.Options;
pub const NbtReadLimits = Types.NbtReadLimits;

pub const Tag = Tags.Tag;
pub const EndTag = Tags.EndTag;
pub const ByteTag = Tags.ByteTag;
pub const ShortTag = Tags.ShortTag;
pub const IntTag = Tags.IntTag;
pub const LongTag = Tags.LongTag;
pub const FloatTag = Tags.FloatTag;
pub const DoubleTag = Tags.DoubleTag;
pub const ByteArrayTag = Tags.ByteArrayTag;
pub const StringTag = Tags.StringTag;
pub const ListTag = Tags.ListTag;
pub const CompoundTag = Tags.CompoundTag;
pub const IntArrayTag = Tags.IntArrayTag;
pub const LongArrayTag = Tags.LongArrayTag;
