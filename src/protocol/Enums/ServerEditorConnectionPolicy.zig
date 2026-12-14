pub const ServerEditorConnectionPolicy = enum(i32) {
    MatchWorldType = 0,
    EditorOnly = 1,
    VanillaOnly = 2,
    Mixed = 3,
    _,
};
