pub const PlayerPermissionLevel = enum(i8) {
    Visitor = 0,
    Member = 1,
    Operator = 2,
    Custom = 3,
    _,
};
