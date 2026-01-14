const std = @import("std");
const zecho = @import("zecho");

pub fn main() !void {
    const address = try std.net.Address.parseIp4("127.0.0.1", 8080);
    var server = try address.listen(.{ .reuse_address = true });

    defer server.deinit();

    var client = try server.accept();
    var buffer: [1024]u8 = undefined;
    client.stream.close();

    while (true) {
        const byte_size = try client.stream.read(buffer[0..]);
        try client.stream.writeAll(buffer[0..byte_size]);
    }
}
