const std = @import("std");

// server = Server{}; server.init(); server.run() --> it start accepting connection,server.deinit() we can deinit as well
pub fn main() !void {}

const Server = struct {
    address: std.net.Address = undefined,
    server: std.net.Server = undefined,
    noOfThreads: u8 = 0,
    threadSize: u8 = 10,
    mutex: std.Thread.Mutex = .{},

    pub fn init(self: *Server) !void {
        self.address = try std.net.Address.parseIp4("127.0.0.1", 8080);
        std.debug.print("address: {any}\n",  .{self.address});
        self.server = try self.address.listen(.{ .reuse_address = true });
        std.debug.print("Server: {any}\n",  .{self.server});

        _ = try std.Thread.spawn(.{},Server.run, .{self});
    }

    pub fn deinit(self: *Server) void {
        self.server.deinit();
    }

    fn run(self: *Server) void {
        while (true) {
            self.mutex.lock();
            if (self.noOfThreads < self.threadSize) {
                self.noOfThreads += 1;
                self.mutex.unlock();
                _ =  std.Thread.spawn(.{}, Server.clientHandler, .{ self }) catch {
                    self.mutex.lock();
                    self.noOfThreads -= 1;
                    self.mutex.unlock();
                continue;
                };
            } else {
                self.mutex.unlock();
                std.Thread.sleep(10 * std.time.ns_per_ms);
            }
        }
    }

    fn clientHandler(self : *Server) void {
        const client =  self.server.accept() catch return;
        var buffer: [1024]u8 = undefined;

        defer {
            self.mutex.lock();
            self.noOfThreads -= 1;
            self.mutex.unlock();
        }

        defer client.stream.close();

        while (true) {
            const byte_size =  client.stream.read(buffer[0..]) catch break;
            if (byte_size == 0) break;
            client.stream.writeAll(buffer[0..byte_size]) catch break;
        }
    }
};


test "Test tcp connection" {
    var server = Server{};
    try  server.init();
    defer server.deinit();
    std.Thread.sleep(100 * std.time.ns_per_ms);
    const address = try std.net.Address.parseIp4("127.0.0.1", 8080);
    var stream = try std.net.tcpConnectToAddress(address);
    defer stream.close();
    _ = try stream.write("Hola!");
    var buffer: [5]u8 = undefined;
    _ = try stream.read(buffer[0..]);
    try std.testing.expect(std.mem.eql(u8, &buffer, "Hola!"));
}
