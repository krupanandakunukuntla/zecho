const std = @import("std");

pub fn main() !void {
    const threadSize: u8 = 10;
    var noOfThreads: u8 = 0;
    const address = try std.net.Address.parseIp4("127.0.0.1", 8080);
    var mutex = std.Thread.Mutex{};
    var server: std.net.Server = try address.listen(.{ .reuse_address = true });
    defer server.deinit();

    // This is cpu intensive. Comeup with better code
    while (true) {
        mutex.lock();
        if (noOfThreads < threadSize) {
            noOfThreads += 1;
            mutex.unlock();
            _ = try std.Thread.spawn(.{}, clientHandler, .{ &server, &noOfThreads, &mutex });
        } else {
            mutex.unlock();
            std.Thread.sleep(10 * std.time.ns_per_ms);
        }
    }
}

fn clientHandler(server: *std.net.Server, noOfThreads: *u8, mutex: *std.Thread.Mutex) !void {
    const client = try server.accept();
    var buffer: [1024]u8 = undefined;

    defer {
        mutex.lock();
        noOfThreads.* -= 1;
        mutex.unlock();
    }

    defer client.stream.close();

    while (true) {
        const byte_size = try client.stream.read(buffer[0..]);
        if (byte_size == 0) break;
        try client.stream.writeAll(buffer[0..byte_size]);
    }
}
