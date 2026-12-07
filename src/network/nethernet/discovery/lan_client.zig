const std = @import("std");
const net = std.Io.net;

const BinaryStream = @import("../../../binarystream/root.zig").BinaryStream;
const LanDiscovery = @import("./lan.zig").LanDiscovery;
const NetherNetClient = @import("../client.zig").NetherNetClient;
const NethernetSignal = @import("../Types/NethernetSignal.zig").NethernetSignal;
const ServerAdvertisement = @import("../Types/ServerAdvertisement.zig").ServerAdvertisement;
const LanConnectOptions = @import("../Types/LanConnectOptions.zig").LanConnectOptions;
const LanDiscoverOptions = @import("../Types/LanDiscoverOptions.zig").LanDiscoverOptions;
const LanServerCallback = @import("../Types/LanDiscoverOptions.zig").LanServerCallback;

const defaultOfferBufSize: usize = 4 * 1024;
const maxEarlyCandidates: usize = 16;
const maxCandidateTextLen: usize = 256;

pub const LanClient = struct {
    pub fn connect(client: *NetherNetClient, options: LanConnectOptions) !void {
        if (options.remoteId == 0) return error.InvalidArgument;
        if (client.stoppedEvent.isSet()) return error.Canceled;

        const connectionId = if (options.connectionId != 0)
            options.connectionId
        else
            try NetherNetClient.generateNetworkId(client.io);

        errdefer client.disconnect();

        var lan = try LanDiscovery.init(client.io, options.bindAddress);
        defer lan.deinit();

        var offerBuf: [defaultOfferBufSize]u8 = undefined;
        const offer = try client.createOffer(&offerBuf);

        try lan.sendSignal(
            client.networkId,
            options.remoteId,
            connectionId,
            options.address,
            .ConnectRequest,
            offer,
        );

        const recvBuf = try client.allocator.alloc(u8, 65507);
        defer client.allocator.free(recvBuf);

        var earlyCandidates: [maxEarlyCandidates][maxCandidateTextLen]u8 = undefined;
        var earlyCandidateLens: [maxEarlyCandidates]usize = @splat(0);
        var earlyCandidateCount: usize = 0;

        const timeoutMs: u64 = if (options.negotiationTimeoutMs == 0) 15_000 else options.negotiationTimeoutMs;
        const retryMs: u64 = if (options.retransmitIntervalMs == 0) 500 else options.retransmitIntervalMs;
        const startNs = std.Io.Clock.awake.now(client.io).nanoseconds;
        const deadlineNs: i96 = startNs + @as(i96, @intCast(timeoutMs)) * std.time.ns_per_ms;

        var answerAccepted = false;

        while (true) {
            switch (client.state.load(.acquire)) {
                .connected => return,
                .closed => return error.ConnectionFailed,
                .idle => {},
            }
            if (client.stoppedEvent.isSet()) return error.Canceled;

            const nowNs = std.Io.Clock.awake.now(client.io).nanoseconds;
            if (nowNs >= deadlineNs) return error.Timeout;
            const remainingMs: u64 = @intCast(@max(@divTrunc(deadlineNs - nowNs, std.time.ns_per_ms), 1));
            const waitMs = if (!answerAccepted) @min(retryMs, remainingMs) else remainingMs;

            const SelectResult = union(enum) {
                recv: anyerror!net.IncomingMessage,
                tick: std.Io.Cancelable!void,
                ready: std.Io.Cancelable!void,
                stopped: std.Io.Cancelable!void,
            };
            var selectBuf: [4]SelectResult = undefined;
            var pending = std.Io.Select(SelectResult).init(client.io, &selectBuf);
            defer pending.cancelDiscard();

            try pending.concurrent(.recv, receiveDatagram, .{ &lan, recvBuf });
            try pending.concurrent(.tick, std.Io.Timeout.sleep, .{
                .{ .duration = .{ .raw = .fromMilliseconds(@intCast(waitMs)), .clock = .awake } },
                client.io,
            });
            try pending.concurrent(.ready, std.Io.Event.wait, .{ &client.readyEvent, client.io });
            try pending.concurrent(.stopped, std.Io.Event.wait, .{ &client.stoppedEvent, client.io });

            switch (try pending.await()) {
                .ready => {
                    if (client.isConnected()) return;
                    return error.ConnectionFailed;
                },
                .stopped => return error.Canceled,
                .tick => {
                    const tickNow = std.Io.Clock.awake.now(client.io).nanoseconds;
                    if (tickNow >= deadlineNs) return error.Timeout;
                    if (!answerAccepted) {
                        lan.sendSignal(
                            client.networkId,
                            options.remoteId,
                            connectionId,
                            options.address,
                            .ConnectRequest,
                            offer,
                        ) catch {};
                    }
                },
                .recv => |res| {
                    const msg = res catch |err| switch (err) {
                        error.Canceled => return error.Canceled,
                        else => continue,
                    };
                    const pkt = (lan.decode(msg.data) catch continue) orelse continue;
                    if (pkt.typ != .Message) continue;

                    if (pkt.ack) |ack| {
                        if (ack.recipientId == client.networkId and
                            ack.senderId != client.networkId and
                            ack.senderId != 0)
                        {
                            lan.sendAck(msg.from, client.networkId, ack.senderId, ack.token, ack.seq) catch {};
                        }
                    }

                    if (pkt.senderId != options.remoteId or pkt.recipientId != client.networkId) continue;
                    const sig = NethernetSignal.fromString(pkt.data) catch continue;
                    if (sig.connectionId != connectionId) continue;

                    switch (sig.typ) {
                        .ConnectResponse => {
                            if (!answerAccepted) {
                                try client.acceptAnswer(sig.data);
                                answerAccepted = true;
                                for (0..earlyCandidateCount) |i| {
                                    client.addRemoteCandidate(earlyCandidates[i][0..earlyCandidateLens[i]]) catch {};
                                }
                                earlyCandidateCount = 0;
                            }
                        },
                        .CandidateAdd => {
                            if (answerAccepted) {
                                client.addRemoteCandidate(sig.data) catch {};
                            } else if (earlyCandidateCount < maxEarlyCandidates and sig.data.len <= maxCandidateTextLen) {
                                @memcpy(earlyCandidates[earlyCandidateCount][0..sig.data.len], sig.data);
                                earlyCandidateLens[earlyCandidateCount] = sig.data.len;
                                earlyCandidateCount += 1;
                            }
                        },
                        .ConnectError => return error.ConnectionRejected,
                        .ConnectRequest => {},
                    }
                },
            }
        }
    }

    pub fn discover(
        io: std.Io,
        options: LanDiscoverOptions,
        callback: LanServerCallback,
        context: ?*anyopaque,
    ) !usize {
        const localId = if (options.networkId != 0)
            options.networkId
        else
            try NetherNetClient.generateNetworkId(io);

        var lan = try LanDiscovery.init(io, options.bindAddress);
        defer lan.deinit();

        var wireBuf: [4096]u8 = undefined;
        try lan.send(options.targetAddress, .{
            .typ = .Request,
            .senderId = localId,
            .recipientId = 0,
            .data = &.{},
        }, &wireBuf);

        var seenIds: [64]u64 = undefined;
        var seenCount: usize = 0;
        var foundCount: usize = 0;

        const timeoutMs: u64 = if (options.timeoutMs == 0) 2_000 else options.timeoutMs;
        const retryMs: u64 = if (options.retryIntervalMs == 0) 500 else options.retryIntervalMs;
        const startNs = std.Io.Clock.awake.now(io).nanoseconds;
        const deadlineNs: i96 = startNs + @as(i96, @intCast(timeoutMs)) * std.time.ns_per_ms;

        var recvBuf: [4096]u8 = undefined;

        while (true) {
            const nowNs = std.Io.Clock.awake.now(io).nanoseconds;
            if (nowNs >= deadlineNs) break;
            const remainingMs: u64 = @intCast(@max(@divTrunc(deadlineNs - nowNs, std.time.ns_per_ms), 1));
            const waitMs = @min(retryMs, remainingMs);

            const SelectResult = union(enum) {
                recv: anyerror!net.IncomingMessage,
                tick: std.Io.Cancelable!void,
            };
            var selectBuf: [2]SelectResult = undefined;
            var pending = std.Io.Select(SelectResult).init(io, &selectBuf);
            defer pending.cancelDiscard();

            try pending.concurrent(.recv, receiveDatagram, .{ &lan, &recvBuf });
            try pending.concurrent(.tick, std.Io.Timeout.sleep, .{
                .{ .duration = .{ .raw = .fromMilliseconds(@intCast(waitMs)), .clock = .awake } },
                io,
            });

            switch (try pending.await()) {
                .tick => {
                    const tickNow = std.Io.Clock.awake.now(io).nanoseconds;
                    if (tickNow >= deadlineNs) break;
                    lan.send(options.targetAddress, .{
                        .typ = .Request,
                        .senderId = localId,
                        .recipientId = 0,
                        .data = &.{},
                    }, &wireBuf) catch {};
                },
                .recv => |res| {
                    const msg = res catch continue;
                    const pkt = (lan.decode(msg.data) catch continue) orelse continue;
                    if (pkt.typ != .Response or pkt.senderId == 0 or pkt.senderId == localId) continue;

                    if (std.mem.indexOfScalar(u64, seenIds[0..seenCount], pkt.senderId) != null) continue;

                    var stream = BinaryStream.init(@constCast(pkt.data), 0);
                    const ad = ServerAdvertisement.read(&stream) catch continue;

                    if (seenCount < seenIds.len) {
                        seenIds[seenCount] = pkt.senderId;
                        seenCount += 1;
                    }
                    foundCount += 1;

                    if (!callback(pkt.senderId, msg.from, ad, context)) break;
                },
            }
        }

        return foundCount;
    }

    fn receiveDatagram(lan: *LanDiscovery, buf: []u8) anyerror!net.IncomingMessage {
        return lan.socket.receive(lan.io, buf);
    }
};
