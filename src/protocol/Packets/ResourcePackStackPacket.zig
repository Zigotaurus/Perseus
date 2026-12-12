const BinaryStream = @import("../../binarystream/root.zig").BinaryStream;
const EditorPackType = @import("../Enums/EditorPackType.zig").EditorPackType;
const Experiments = @import("../Types/Experiments.zig").Experiments;
const PackInstanceIdList = @import("../Types/PackInstanceIdList.zig").PackInstanceIdList;

pub const ResourcePackStackPacket = struct {
    texturePackRequired: bool,
    texturePackList: PackInstanceIdList = .{},
    baseGameVersion: []const u8,
    experiments: Experiments = .{},
    editorPackTypes: EditorPackType = .None,

    pub fn read(stream: *BinaryStream) !ResourcePackStackPacket {
        const texturePackRequired = try stream.readBool();
        const texturePackList = try PackInstanceIdList.read(stream);
        const baseGameVersion = try stream.readVarString();
        const experiments = try Experiments.read(stream);
        const editorPackTypes: EditorPackType = @fromBackingInt(try stream.readU8());

        return .{
            .texturePackRequired = texturePackRequired,
            .texturePackList = texturePackList,
            .baseGameVersion = baseGameVersion,
            .experiments = experiments,
            .editorPackTypes = editorPackTypes,
        };
    }

    pub fn write(self: ResourcePackStackPacket, stream: *BinaryStream) !void {
        try stream.writeBool(self.texturePackRequired);
        try self.texturePackList.write(stream);
        try stream.writeVarString(self.baseGameVersion);
        try self.experiments.write(stream);
        try stream.writeU8(@backingInt(self.editorPackTypes));
    }
};
