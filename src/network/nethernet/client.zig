const std = @import("std");

const rtc = @import("../rtc/root.zig");
const LanClient = @import("./discovery/lan_client.zig").LanClient;
const HttpSignalingClient = @import("./signaling/http_client.zig").HttpSignalingClient;

const NetherNetDataChannel = @import("./enums/NetherNetDataChannel.zig").NetherNetDataChannel;
const NetherNetClientState = @import("./enums/NetherNetClientState.zig").NetherNetClientState;
const NetherNetClientOptions = @import("./Types/NetherNetClientOptions.zig").NetherNetClientOptions;
const NetherNetClientDataCallback = @import("./Types/NetherNetClientDataCallback.zig").NetherNetClientDataCallback;
const NetherNetClientStateCallback = @import("./Types/NetherNetClientStateCallback.zig").NetherNetClientStateCallback;
const HttpConnectOptions = @import("./Types/HttpConnectOptions.zig").HttpConnectOptions;
const HttpUri = @import("./Types/HttpUri.zig").HttpUri;
const LanConnectOptions = @import("./Types/LanConnectOptions.zig").LanConnectOptions;
const LanDiscoverOptions = @import("./Types/LanDiscoverOptions.zig").LanDiscoverOptions;
const LanServerCallback = @import("./Types/LanDiscoverOptions.zig").LanServerCallback;

const noPeerId: rtc.PeerId = std.math.maxInt(rtc.PeerId);
const noStreamId: u32 = std.math.maxInt(u32);

pub const NetherNetClient = struct {
    io: std.Io,
    allocator: std.mem.Allocator,
    webrtc: rtc.WebRtc,
    networkId: u64,
    mutex: std.Io.Mutex = .init,
    activePeerId: std.atomic.Value(rtc.PeerId) = .init(noPeerId),
    reliableStream: std.atomic.Value(u32) = .init(noStreamId),
    unreliableStream: std.atomic.Value(u32) = .init(noStreamId),
    state: std.atomic.Value(NetherNetClientState) = .init(.idle),
    rtcStarted: bool = false,
    rtcFuture: ?std.Io.Future(void) = null,
    readyEvent: std.Io.Event = .unset,
    stoppedEvent: std.Io.Event = .unset,
    dataCallback: std.atomic.Value(?NetherNetClientDataCallback) = .init(null),
    dataContext: std.atomic.Value(?*anyopaque) = .init(null),
    stateCallback: ?NetherNetClientStateCallback = null,
    stateContext: ?*anyopaque = null,

    pub fn init(
        io: std.Io,
        allocator: std.mem.Allocator,
        options: NetherNetClientOptions,
    ) !NetherNetClient {
        const networkId = if (options.networkId != 0)
            options.networkId
        else
            try generateNetworkId(io);

        var webrtc = try rtc.WebRtc.init(allocator, io, .{
            .bindAddress = options.rtcAddress,
            .advertisedAddress = options.advertisedAddress,
            .maxPeers = 1,
        });
        errdefer webrtc.deinit();

        return .{
            .io = io,
            .allocator = allocator,
            .webrtc = webrtc,
            .networkId = networkId,
        };
    }

    pub fn deinit(self: *NetherNetClient) void {
        self.disconnect();
        self.joinRtc();
        self.webrtc.setEventCallback(null, null);
        self.webrtc.deinit();
    }

    pub fn localNetworkId(self: *const NetherNetClient) u64 {
        return self.networkId;
    }

    pub fn localPort(self: *const NetherNetClient) u16 {
        return self.webrtc.localPort();
    }

    pub fn isConnected(self: *const NetherNetClient) bool {
        return self.state.load(.acquire) == .connected;
    }

    pub fn setDataCallback(
        self: *NetherNetClient,
        callback: ?NetherNetClientDataCallback,
        context: ?*anyopaque,
    ) void {
        self.mutex.lockUncancelable(self.io);
        defer self.mutex.unlock(self.io);
        if (callback == null) {
            self.dataCallback.store(null, .release);
            self.dataContext.store(null, .release);
        } else {
            self.dataContext.store(context, .release);
            self.dataCallback.store(callback, .release);
        }
    }

    pub fn setStateCallback(
        self: *NetherNetClient,
        callback: ?NetherNetClientStateCallback,
        context: ?*anyopaque,
    ) void {
        self.mutex.lockUncancelable(self.io);
        defer self.mutex.unlock(self.io);
        self.stateCallback = callback;
        self.stateContext = context;
    }

    pub fn queryHttp(
        self: *NetherNetClient,
        options: HttpConnectOptions,
        output: []u8,
    ) ![]const u8 {
        const includeParams = options.clientVersion != null and
            options.protocolVersion != null and
            options.platform != null;
        return HttpSignalingClient.queryJoin(
            self.io,
            self.allocator,
            options,
            self.networkId,
            includeParams,
            output,
            &self.stoppedEvent,
        );
    }

    pub fn connectHttp(self: *NetherNetClient, options: HttpConnectOptions) !void {
        return HttpSignalingClient.connect(self, options);
    }

    pub fn connectHttpUri(
        self: *NetherNetClient,
        uri: []const u8,
        options: HttpConnectOptions,
    ) !void {
        const parsed = try HttpUri.parse(uri);
        var resolved = options;
        resolved.host = parsed.host;
        resolved.port = parsed.port;
        resolved.tls = parsed.tls;
        return HttpSignalingClient.connect(self, resolved);
    }

    pub fn connectLan(self: *NetherNetClient, options: LanConnectOptions) !void {
        return LanClient.connect(self, options);
    }

    pub fn discoverLan(
        io: std.Io,
        options: LanDiscoverOptions,
        callback: LanServerCallback,
        context: ?*anyopaque,
    ) !usize {
        return LanClient.discover(io, options, callback, context);
    }

    pub fn createOffer(self: *NetherNetClient, output: []u8) ![]const u8 {
        if (self.activePeerId.load(.acquire) != noPeerId or self.stoppedEvent.isSet()) {
            return error.AlreadyStarted;
        }

        const res = try self.webrtc.createOfferPeer(output);

        self.mutex.lockUncancelable(self.io);
        if (self.activePeerId.load(.monotonic) != noPeerId or self.stoppedEvent.isSet()) {
            self.mutex.unlock(self.io);
            self.webrtc.closePeer(res.peerId);
            return error.AlreadyStarted;
        }
        self.activePeerId.store(res.peerId, .release);
        self.mutex.unlock(self.io);
        return res.offer;
    }

    pub fn acceptAnswer(self: *NetherNetClient, answer: []const u8) !void {
        if (answer.len == 0 or std.mem.indexOfScalar(u8, answer, 0) != null or
            !std.mem.startsWith(u8, answer, "v=0"))
            return error.InvalidAnswer;
        if (self.stoppedEvent.isSet()) return error.Canceled;

        const peerId = self.activePeerId.load(.acquire);
        if (peerId == noPeerId) return error.NotStarted;

        self.webrtc.setEventCallback(onRtcEvent, self);
        try self.webrtc.acceptAnswer(peerId, answer);

        _ = try self.webrtc.openDataChannel(peerId, .{
            .label = "ReliableDataChannel",
            .channelType = .Reliable,
        });
        _ = try self.webrtc.openDataChannel(peerId, .{
            .label = "UnreliableDataChannel",
            .channelType = .PartialReliableRexmitUnordered,
            .reliabilityParameter = 0,
        });

        try self.startRtc();
    }

    pub fn addRemoteCandidate(self: *NetherNetClient, candidate: []const u8) !void {
        const peerId = self.activePeerId.load(.acquire);
        if (peerId == noPeerId) return error.NotStarted;
        try self.webrtc.addRemoteCandidate(peerId, candidate);
    }

    pub fn waitConnected(self: *NetherNetClient, timeoutMs: u32) !void {
        switch (self.state.load(.acquire)) {
            .connected => return,
            .closed => return error.ConnectionFailed,
            .idle => {},
        }
        if (self.stoppedEvent.isSet()) return error.Canceled;

        const Result = union(enum) {
            ready: std.Io.Cancelable!void,
            stopped: std.Io.Cancelable!void,
            timeout: std.Io.Cancelable!void,
        };
        var selectBuf: [3]Result = undefined;
        var pending = std.Io.Select(Result).init(self.io, &selectBuf);
        defer pending.cancelDiscard();

        try pending.concurrent(.ready, std.Io.Event.wait, .{ &self.readyEvent, self.io });
        try pending.concurrent(.stopped, std.Io.Event.wait, .{ &self.stoppedEvent, self.io });
        if (timeoutMs > 0) {
            try pending.concurrent(.timeout, std.Io.Timeout.sleep, .{
                .{ .duration = .{ .raw = .fromMilliseconds(timeoutMs), .clock = .awake } },
                self.io,
            });
        }

        switch (try pending.await()) {
            .ready => {
                if (self.isConnected()) return;
                return error.ConnectionFailed;
            },
            .stopped => return error.Canceled,
            .timeout => {
                self.disconnect();
                return error.Timeout;
            },
        }
    }

    pub fn send(
        self: *NetherNetClient,
        channel: NetherNetDataChannel,
        data: []const u8,
    ) !void {
        const peerId, const stream = try self.channelTarget(channel);
        try self.webrtc.send(peerId, stream, data, true);
    }

    pub fn sendBatch(
        self: *NetherNetClient,
        channel: NetherNetDataChannel,
        messages: []const []const u8,
    ) !usize {
        const peerId, const stream = try self.channelTarget(channel);
        return self.webrtc.sendBatch(peerId, stream, messages, true);
    }

    pub fn stop(self: *NetherNetClient) void {
        self.stoppedEvent.set(self.io);
        self.readyEvent.set(self.io);
        self.webrtc.stop();
    }

    pub fn disconnect(self: *NetherNetClient) void {
        self.transitionDisconnected(true);
    }

    pub fn wait(self: *NetherNetClient) void {
        self.joinRtc();
    }

    pub fn generateNetworkId(io: std.Io) !u64 {
        var bytes: [8]u8 = undefined;
        while (true) {
            try io.randomSecure(&bytes);
            const id = std.mem.readInt(u64, &bytes, .little);
            if (id != 0) return id;
        }
    }

    fn channelTarget(self: *const NetherNetClient, channel: NetherNetDataChannel) !struct { rtc.PeerId, u16 } {
        if (!self.isConnected()) return error.NotConnected;
        const peerId = self.activePeerId.load(.acquire);
        if (peerId == noPeerId) return error.NotConnected;
        const stream = switch (channel) {
            .Reliable => self.reliableStream.load(.acquire),
            .Unreliable => self.unreliableStream.load(.acquire),
        };
        if (stream == noStreamId) return error.ChannelNotOpen;
        return .{ peerId, @intCast(stream) };
    }

    fn startRtc(self: *NetherNetClient) !void {
        self.mutex.lockUncancelable(self.io);
        if (self.rtcStarted) {
            self.mutex.unlock(self.io);
            return;
        }
        self.rtcStarted = true;
        self.mutex.unlock(self.io);

        const future = self.io.concurrent(runRtc, .{self}) catch |err| {
            self.mutex.lockUncancelable(self.io);
            self.rtcStarted = false;
            self.mutex.unlock(self.io);
            return err;
        };

        self.mutex.lockUncancelable(self.io);
        self.rtcFuture = future;
        self.mutex.unlock(self.io);
    }

    fn joinRtc(self: *NetherNetClient) void {
        const future = blk: {
            self.mutex.lockUncancelable(self.io);
            defer self.mutex.unlock(self.io);
            const f = self.rtcFuture;
            self.rtcFuture = null;
            break :blk f;
        };
        if (future) |f| {
            var copy = f;
            copy.await(self.io);
        }
    }

    fn runRtc(self: *NetherNetClient) void {
        self.webrtc.run() catch {};
        self.transitionDisconnected(false);
    }

    fn transitionDisconnected(self: *NetherNetClient, stopAndClosePeer: bool) void {
        var peerToClose: rtc.PeerId = noPeerId;
        var notifyCb: ?NetherNetClientStateCallback = null;
        var notifyCtx: ?*anyopaque = null;

        {
            self.mutex.lockUncancelable(self.io);
            defer self.mutex.unlock(self.io);

            peerToClose = self.activePeerId.swap(noPeerId, .acq_rel);
            self.reliableStream.store(noStreamId, .release);
            self.unreliableStream.store(noStreamId, .release);

            if (self.state.swap(.closed, .acq_rel) == .connected) {
                notifyCb = self.stateCallback;
                notifyCtx = self.stateContext;
            }
        }

        if (stopAndClosePeer) {
            if (peerToClose != noPeerId) self.webrtc.closePeer(peerToClose);
            self.stop();
        } else {
            self.readyEvent.set(self.io);
        }

        if (notifyCb) |cb| cb(.Disconnected, notifyCtx);
    }

    fn onRtcEvent(context: ?*anyopaque, peerId: rtc.PeerId, event: rtc.PeerEvent) void {
        const self: *NetherNetClient = @ptrCast(@alignCast(context orelse return));

        switch (event) {
            .connected => {},
            .disconnected => {
                self.transitionDisconnected(false);
                self.webrtc.stop();
            },
            .channelOpen => |channel| {
                const kind = NetherNetDataChannel.fromLabel(channel.label()) orelse return;
                var notifyCb: ?NetherNetClientStateCallback = null;
                var notifyCtx: ?*anyopaque = null;
                var becameReady = false;

                {
                    self.mutex.lockUncancelable(self.io);
                    defer self.mutex.unlock(self.io);

                    if (self.activePeerId.load(.monotonic) != peerId) return;
                    switch (kind) {
                        .Reliable => self.reliableStream.store(channel.streamId, .release),
                        .Unreliable => self.unreliableStream.store(channel.streamId, .release),
                    }

                    if (self.state.load(.monotonic) == .idle and
                        self.reliableStream.load(.monotonic) != noStreamId and
                        self.unreliableStream.load(.monotonic) != noStreamId)
                    {
                        self.state.store(.connected, .release);
                        becameReady = true;
                        notifyCb = self.stateCallback;
                        notifyCtx = self.stateContext;
                    }
                }

                if (becameReady) {
                    self.readyEvent.set(self.io);
                    if (notifyCb) |cb| cb(.Connected, notifyCtx);
                }
            },
            .channelMessage => |message| {
                if (message.data.len == 0) return;
                if (self.activePeerId.load(.acquire) != peerId) return;
                const callback = self.dataCallback.load(.acquire) orelse return;
                const ctx = self.dataContext.load(.acquire);

                const sid: u32 = message.channel.streamId;
                const channelType: NetherNetDataChannel = if (self.reliableStream.load(.acquire) == sid)
                    .Reliable
                else if (self.unreliableStream.load(.acquire) == sid)
                    .Unreliable
                else blk: {
                    const parsed = NetherNetDataChannel.fromLabel(message.channel.label()) orelse return;
                    switch (parsed) {
                        .Reliable => self.reliableStream.store(sid, .release),
                        .Unreliable => self.unreliableStream.store(sid, .release),
                    }
                    break :blk parsed;
                };

                callback(channelType, message.data, ctx);
            },
        }
    }
};
