const std = @import("std");
const net = std.Io.net;

const NetherNetClient = @import("../client.zig").NetherNetClient;
const HttpConnectOptions = @import("../Types/HttpConnectOptions.zig").HttpConnectOptions;
const HttpExchangeArgs = @import("../Types/HttpExchangeArgs.zig").HttpExchangeArgs;
const TlsBuffers = @import("../Types/TlsBuffers.zig").TlsBuffers;

const maxHeadersBytes: usize = 16 * 1024;
const maxHeaderLineBytes: usize = 8 * 1024;
const defaultOfferBufSize: usize = 4 * 1024;

pub const HttpSignalingClient = struct {
    pub fn connect(client: *NetherNetClient, options: HttpConnectOptions) !void {
        if (client.stoppedEvent.isSet()) return error.Canceled;
        errdefer client.disconnect();

        if (options.clientVersion != null and options.protocolVersion != null and options.platform != null) {
            var discoveryBuf: [4096]u8 = undefined;
            _ = try queryJoin(
                client.io,
                client.allocator,
                options,
                client.networkId,
                true,
                &discoveryBuf,
                &client.stoppedEvent,
            );
        }

        if (options.probeCapabilities) {
            var capBuf: [4096]u8 = undefined;
            _ = try queryJoin(
                client.io,
                client.allocator,
                options,
                client.networkId,
                false,
                &capBuf,
                &client.stoppedEvent,
            );
        }

        var offerBuf: [defaultOfferBufSize]u8 = undefined;
        const rawOffer = try client.createOffer(&offerBuf);

        var transformedBuf: ?[]u8 = null;
        defer if (transformedBuf) |buf| client.allocator.free(buf);

        const finalOffer = if (options.transformOffer) |transform| blk: {
            const buf = try client.allocator.alloc(u8, options.maxSdpLength);
            transformedBuf = buf;
            break :blk try transform(rawOffer, buf, options.transformContext);
        } else rawOffer;

        if (finalOffer.len == 0 or finalOffer.len > options.maxSdpLength) return error.InvalidOffer;

        const answerBuf = try client.allocator.alloc(u8, options.maxSdpLength);
        defer client.allocator.free(answerBuf);

        const answer = try postOffer(
            client.io,
            client.allocator,
            options,
            client.networkId,
            finalOffer,
            answerBuf,
            &client.stoppedEvent,
        );

        try client.acceptAnswer(answer);
        try client.waitConnected(options.negotiationTimeoutMs);
    }

    pub fn queryJoin(
        io: std.Io,
        allocator: std.mem.Allocator,
        options: HttpConnectOptions,
        networkId: u64,
        includeDiscoveryParams: bool,
        output: []u8,
        stopped: ?*std.Io.Event,
    ) ![]const u8 {
        var pathBuf: [512]u8 = undefined;
        var pathWriter = std.Io.Writer.fixed(&pathBuf);
        try pathWriter.writeAll("/v1/join");

        if (includeDiscoveryParams) {
            if (options.clientVersion) |version| {
                if (options.protocolVersion) |protocol| {
                    if (options.platform) |platform| {
                        const hex = "0123456789ABCDEF";
                        try pathWriter.writeAll("?version=");
                        for (version) |c| {
                            if (std.ascii.isAlphanumeric(c) or c == '-' or c == '_' or c == '.' or c == '~') {
                                try pathWriter.writeByte(c);
                            } else {
                                try pathWriter.writeAll(&.{ '%', hex[c >> 4], hex[c & 0x0f] });
                            }
                        }
                        try pathWriter.print("&protocol={d}&platform={d}&id={d}", .{
                            protocol,
                            platform,
                            networkId,
                        });
                    }
                }
            }
        }

        const len = try exchange(.{
            .io = io,
            .allocator = allocator,
            .options = options,
            .method = "GET",
            .path = pathWriter.buffered(),
            .contentType = null,
            .accept = "application/json",
            .body = &.{},
            .output = output,
            .maxResponseLen = output.len,
        }, stopped);
        return output[0..len];
    }

    pub fn postOffer(
        io: std.Io,
        allocator: std.mem.Allocator,
        options: HttpConnectOptions,
        networkId: u64,
        offer: []const u8,
        output: []u8,
        stopped: ?*std.Io.Event,
    ) ![]const u8 {
        if (offer.len == 0 or offer.len > options.maxSdpLength) return error.InvalidOffer;

        var pathBuf: [64]u8 = undefined;
        const path = try std.fmt.bufPrint(&pathBuf, "/v1/join/{d}", .{networkId});

        const len = try exchange(.{
            .io = io,
            .allocator = allocator,
            .options = options,
            .method = "POST",
            .path = path,
            .contentType = "application/sdp",
            .accept = "application/sdp",
            .body = offer,
            .output = output,
            .maxResponseLen = @min(output.len, options.maxSdpLength),
        }, stopped);
        const body = output[0..len];
        if (body.len == 0) return error.InvalidAnswer;

        const trimmed = std.mem.trim(u8, body, " \t\r\n");
        if (trimmed.len > 0 and for (trimmed) |c| {
            if (!std.ascii.isDigit(c)) break false;
        } else true) {
            return error.SignalingRejected;
        }

        if (!std.mem.startsWith(u8, body, "v=0") or std.mem.indexOfScalar(u8, body, 0) != null) {
            return error.InvalidAnswer;
        }
        return body;
    }

    fn exchange(args: HttpExchangeArgs, stopped: ?*std.Io.Event) !usize {
        if (args.options.host.len == 0 or args.options.port == 0) return error.InvalidHostName;

        const timeoutMs = if (args.options.requestTimeoutMs == 0) 30_000 else args.options.requestTimeoutMs;

        const Result = union(enum) {
            done: anyerror!usize,
            timeout: std.Io.Cancelable!void,
            stopped: std.Io.Cancelable!void,
        };
        var selectBuf: [3]Result = undefined;
        var pending = std.Io.Select(Result).init(args.io, &selectBuf);
        defer pending.cancelDiscard();

        try pending.concurrent(.done, exchangeTask, .{args});
        try pending.concurrent(.timeout, std.Io.Timeout.sleep, .{
            .{ .duration = .{ .raw = .fromMilliseconds(timeoutMs), .clock = .awake } },
            args.io,
        });
        if (stopped) |event| {
            try pending.concurrent(.stopped, std.Io.Event.wait, .{ event, args.io });
        }

        return switch (try pending.await()) {
            .done => |res| res,
            .timeout => error.Timeout,
            .stopped => error.Canceled,
        };
    }

    fn exchangeTask(args: HttpExchangeArgs) anyerror!usize {
        const cleanHost = if (args.options.host.len >= 2 and
            args.options.host[0] == '[' and
            args.options.host[args.options.host.len - 1] == ']')
            args.options.host[1 .. args.options.host.len - 1]
        else
            args.options.host;

        var tcp = if (net.IpAddress.parse(cleanHost, args.options.port)) |addr|
            try addr.connect(args.io, .{ .mode = .stream })
        else |_| blk: {
            const hostName = try net.HostName.init(cleanHost);
            break :blk try hostName.connect(args.io, args.options.port, .{ .mode = .stream });
        };
        defer tcp.close(args.io);

        var reqHeaderBuf: [1024]u8 = undefined;
        var headerWriter = std.Io.Writer.fixed(&reqHeaderBuf);
        try headerWriter.print("{s} {s} HTTP/1.1\r\nHost: ", .{ args.method, args.path });

        const isIpv6 = std.mem.indexOfScalar(u8, args.options.host, ':') != null and args.options.host[0] != '[';
        if (isIpv6) {
            try headerWriter.print("[{s}]", .{args.options.host});
        } else {
            try headerWriter.writeAll(args.options.host);
        }
        const defaultPort: u16 = if (args.options.tls) 443 else 80;
        if (args.options.port != defaultPort) {
            try headerWriter.print(":{d}", .{args.options.port});
        }
        try headerWriter.writeAll("\r\n");

        if (args.contentType) |ct| try headerWriter.print("Content-Type: {s}\r\n", .{ct});
        try headerWriter.print("Accept: {s}\r\n", .{args.accept});
        if (args.body.len > 0 or std.mem.eql(u8, args.method, "POST")) {
            try headerWriter.print("Content-Length: {d}\r\n", .{args.body.len});
        }
        try headerWriter.writeAll("Connection: close\r\n\r\n");
        const reqHeader = headerWriter.buffered();

        if (args.options.tls) {
            const bufs = try args.allocator.create(TlsBuffers);
            defer args.allocator.destroy(bufs);

            var netReader = tcp.reader(args.io, &bufs.inBuf);
            var netWriter = tcp.writer(args.io, &bufs.outBuf);

            var entropy: [std.crypto.tls.Client.Options.entropy_len]u8 = undefined;
            try args.io.randomSecure(&entropy);

            const now = std.Io.Clock.real.now(args.io);
            var caBundle: std.crypto.Certificate.Bundle = .empty;
            defer caBundle.deinit(args.allocator);
            var caLock: std.Io.RwLock = .init;

            var tlsOptions: std.crypto.tls.Client.Options = .{
                .host = .no_verification,
                .ca = .no_verification,
                .read_buffer = &bufs.tlsReadBuf,
                .write_buffer = &bufs.tlsWriteBuf,
                .entropy = &entropy,
                .realtime_now = now,
            };

            if (args.options.verifyTls) {
                try caBundle.rescan(args.allocator, args.io, now);
                tlsOptions.host = .{ .explicit = args.options.sniHost orelse args.options.host };
                tlsOptions.ca = .{ .bundle = .{
                    .gpa = args.allocator,
                    .io = args.io,
                    .lock = &caLock,
                    .bundle = &caBundle,
                } };
            }

            var tlsClient = try std.crypto.tls.Client.init(
                &netReader.interface,
                &netWriter.interface,
                tlsOptions,
            );

            try tlsClient.writer.writeAll(reqHeader);
            if (args.body.len > 0) try tlsClient.writer.writeAll(args.body);
            try tlsClient.writer.flush();
            try netWriter.interface.flush();

            return readHttpResponse(&tlsClient.reader, args.output, args.maxResponseLen);
        }

        var inBuf: [4096]u8 = undefined;
        var outBuf: [2048]u8 = undefined;
        var netReader = tcp.reader(args.io, &inBuf);
        var netWriter = tcp.writer(args.io, &outBuf);

        try netWriter.interface.writeAll(reqHeader);
        if (args.body.len > 0) try netWriter.interface.writeAll(args.body);
        try netWriter.interface.flush();

        return readHttpResponse(&netReader.interface, args.output, args.maxResponseLen);
    }

    pub fn readHttpResponse(
        reader: *std.Io.Reader,
        output: []u8,
        maxResponseLen: usize,
    ) !usize {
        const limit = @min(output.len, maxResponseLen);
        var headerBytes: usize = 0;

        const statusRaw = reader.takeDelimiterInclusive('\n') catch |err| switch (err) {
            error.EndOfStream => return error.InvalidHttpResponse,
            else => return err,
        };
        if (statusRaw.len > maxHeaderLineBytes) return error.HttpHeadersTooLarge;
        headerBytes += statusRaw.len;

        const statusLine = std.mem.trimEnd(u8, statusRaw[0 .. statusRaw.len - 1], "\r");
        var statusParts = std.mem.tokenizeScalar(u8, statusLine, ' ');
        const version = statusParts.next() orelse return error.InvalidHttpResponse;
        if (!std.mem.startsWith(u8, version, "HTTP/1.")) return error.InvalidHttpResponse;
        const codeText = statusParts.next() orelse return error.InvalidHttpResponse;
        if (codeText.len != 3) return error.InvalidHttpResponse;
        const statusCode = std.fmt.parseInt(u16, codeText, 10) catch return error.InvalidHttpResponse;

        var contentLength: ?usize = null;
        var chunked = false;

        while (true) {
            const rawLine = reader.takeDelimiterInclusive('\n') catch |err| switch (err) {
                error.EndOfStream => return error.InvalidHttpResponse,
                else => return err,
            };
            if (rawLine.len > maxHeaderLineBytes) return error.HttpHeadersTooLarge;
            headerBytes += rawLine.len;
            if (headerBytes > maxHeadersBytes) return error.HttpHeadersTooLarge;

            const line = std.mem.trimEnd(u8, rawLine[0 .. rawLine.len - 1], "\r");
            if (line.len == 0) break;

            const colon = std.mem.indexOfScalar(u8, line, ':') orelse continue;
            const name = std.mem.trim(u8, line[0..colon], " \t");
            const value = std.mem.trim(u8, line[colon + 1 ..], " \t");

            if (std.ascii.eqlIgnoreCase(name, "content-length")) {
                const parsed = std.fmt.parseInt(usize, value, 10) catch return error.InvalidHttpResponse;
                if (contentLength) |prev| {
                    if (prev != parsed) return error.InvalidHttpResponse;
                } else {
                    contentLength = parsed;
                }
            } else if (std.ascii.eqlIgnoreCase(name, "transfer-encoding")) {
                var codings = std.mem.splitScalar(u8, value, ',');
                while (codings.next()) |coding| {
                    if (std.ascii.eqlIgnoreCase(std.mem.trim(u8, coding, " \t"), "chunked")) {
                        chunked = true;
                        break;
                    }
                }
            }
        }

        if (statusCode < 200 or statusCode >= 300) return error.HttpStatusError;

        if (chunked) {
            var total: usize = 0;
            while (true) {
                const rawSize = reader.takeDelimiterInclusive('\n') catch return error.InvalidHttpResponse;
                if (rawSize.len > maxHeaderLineBytes) return error.InvalidHttpResponse;

                const trimmed = std.mem.trim(u8, std.mem.trimEnd(u8, rawSize[0 .. rawSize.len - 1], "\r"), " \t");
                const semi = std.mem.indexOfScalar(u8, trimmed, ';') orelse trimmed.len;
                const sizeHex = std.mem.trim(u8, trimmed[0..semi], " \t");
                if (sizeHex.len == 0) return error.InvalidHttpResponse;

                const chunkLen = std.fmt.parseInt(usize, sizeHex, 16) catch return error.InvalidHttpResponse;
                if (chunkLen == 0) {
                    while (true) {
                        const trailer = reader.takeDelimiterInclusive('\n') catch break;
                        if (std.mem.trimEnd(u8, trailer[0 .. trailer.len - 1], "\r").len == 0) break;
                    }
                    return total;
                }

                if (chunkLen > limit - total) return error.ResponseTooLarge;
                reader.readSliceAll(output[total .. total + chunkLen]) catch return error.InvalidHttpResponse;
                total += chunkLen;

                const crlf = reader.takeDelimiterInclusive('\n') catch return error.InvalidHttpResponse;
                if (std.mem.trimEnd(u8, crlf[0 .. crlf.len - 1], "\r").len != 0) return error.InvalidHttpResponse;
            }
        }

        if (contentLength) |len| {
            if (len > limit) return error.ResponseTooLarge;
            if (len > 0) {
                reader.readSliceAll(output[0..len]) catch return error.InvalidHttpResponse;
            }
            return len;
        }

        const readLen = reader.readSliceShort(output[0..limit]) catch return error.InvalidHttpResponse;
        if (readLen == limit) {
            var extra: [1]u8 = undefined;
            const extraRead = reader.readSliceShort(&extra) catch 0;
            if (extraRead > 0) return error.ResponseTooLarge;
        }
        return readLen;
    }
};
