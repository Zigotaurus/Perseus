const std = @import("std");

pub const HttpUri = struct {
    host: []const u8,
    port: u16,
    tls: bool,

    pub fn parse(raw: []const u8) !HttpUri {
        const trimmed = std.mem.trim(u8, raw, " \t\r\n");
        const rest, const tls, const defaultPort: u16 = if (std.ascii.startsWithIgnoreCase(trimmed, "https://"))
            .{ trimmed["https://".len..], true, 443 }
        else if (std.ascii.startsWithIgnoreCase(trimmed, "http://"))
            .{ trimmed["http://".len..], false, 80 }
        else
            return error.InvalidUri;

        const authorityEnd = std.mem.indexOfAny(u8, rest, "/?#") orelse rest.len;
        const authority = rest[0..authorityEnd];
        if (authority.len == 0 or std.mem.indexOfScalar(u8, authority, '@') != null) {
            return error.InvalidUri;
        }

        const host, const portText: ?[]const u8 = if (authority[0] == '[') blk: {
            const closeBracket = std.mem.indexOfScalar(u8, authority, ']') orelse return error.InvalidUri;
            const after = authority[closeBracket + 1 ..];
            if (after.len == 0) break :blk .{ authority[1..closeBracket], null };
            if (after[0] != ':') return error.InvalidUri;
            break :blk .{ authority[1..closeBracket], after[1..] };
        } else if (std.mem.lastIndexOfScalar(u8, authority, ':')) |colon|
            .{ authority[0..colon], authority[colon + 1 ..] }
        else
            .{ authority, null };

        if (host.len == 0) return error.InvalidUri;
        const port = if (portText) |text| blk: {
            if (text.len == 0) return error.InvalidUri;
            const parsed = std.fmt.parseInt(u16, text, 10) catch return error.InvalidUri;
            if (parsed == 0) return error.InvalidUri;
            break :blk parsed;
        } else defaultPort;

        return .{ .host = host, .port = port, .tls = tls };
    }
};
