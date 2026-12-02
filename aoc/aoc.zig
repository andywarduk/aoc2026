//! Shared Advent of Code helpers.

const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

pub const input = @import("input.zig");

/// Prints the answers for both parts to stdout.
pub fn printAnswers(init: std.process.Init, part1: anytype, part2: anytype) !void {
    const io = init.io;
    var buf: [256]u8 = undefined;
    var fw: Io.File.Writer = .init(.stdout(), io, &buf);
    const w = &fw.interface;
    try w.print("Part 1: {any}\nPart 2: {any}\n", .{ part1, part2 });
    try w.flush();
}

test {
    std.testing.refAllDecls(@This());
}
