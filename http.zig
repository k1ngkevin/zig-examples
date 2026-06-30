// example of http request in zig 0.16
const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var http_client: std.http.Client = .{ .allocator = gpa, .io = io };
    defer http_client.deinit();

    const response: []u8 = try getJoke(gpa, &http_client);
    defer gpa.free(response);

    const JokeResponse = struct {
        value: []const u8,
    };

    var parsed = try std.json.parseFromSlice(JokeResponse, gpa, response, .{ .ignore_unknown_fields = true });
    defer parsed.deinit();

    std.debug.print("{s}\n", .{parsed.value.value});
}

pub fn getJoke(allocator: std.mem.Allocator, client: *std.http.Client) ![]u8 {
    var request = try client.request(.GET, try std.Uri.parse("https://api.chucknorris.io/jokes/random"), .{});
    defer request.deinit();

    try request.sendBodiless();

    var redirect_buffer: [1024]u8 = undefined;
    var response = try request.receiveHead(&redirect_buffer);

    var decompress: std.http.Decompress = undefined;
    var decompress_buffer: [std.compress.flate.max_window_len]u8 = undefined;

    var transfer_buffer: [4096]u8 = undefined;
    var reader = response.readerDecompressing(&transfer_buffer, &decompress, &decompress_buffer);

    var body: std.Io.Writer.Allocating = .init(allocator);
    errdefer body.deinit();

    _ = try reader.streamRemaining(&body.writer);

    return try body.toOwnedSlice();
}
