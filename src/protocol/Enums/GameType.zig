pub const GameType = enum(i32) {
    Undefined = -1,
    Survival = 0,
    Creative = 1,
    Adventure = 2,
    Default = 5,
    Spectator = 6,
    _,
};

pub const WorldDefault: GameType = .Survival;
