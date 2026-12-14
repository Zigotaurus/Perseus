pub const TagType = enum(u8) {
    End = 0,
    Byte = 1,
    Short = 2,
    Int = 3,
    Long = 4,
    Float = 5,
    Double = 6,
    ByteArray = 7,
    String = 8,
    List = 9,
    Compound = 10,
    IntArray = 11,
    LongArray = 12,

    pub inline fn fromByte(byte: u8) !TagType {
        if (byte > @backingInt(TagType.LongArray)) return error.InvalidTagType;
        return @fromBackingInt(byte);
    }

    pub inline fn toByte(self: TagType) u8 {
        return @backingInt(self);
    }
};
