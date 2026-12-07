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
    try w.print("Part 1: " ++ fmtSpec(@TypeOf(part1)) ++ "\nPart 2: " ++ fmtSpec(@TypeOf(part2)) ++ "\n", .{ part1, part2 });
    try w.flush();
}

/// Picks `{s}` for byte strings and `{any}` for everything else.
fn fmtSpec(comptime T: type) []const u8 {
    return switch (@typeInfo(T)) {
        .pointer => |p| switch (p.size) {
            .slice => if (p.child == u8) "{s}" else "{any}",
            .one => switch (@typeInfo(p.child)) {
                .array => |a| if (a.child == u8) "{s}" else "{any}",
                else => "{any}",
            },
            else => "{any}",
        },
        .array => |a| if (a.child == u8) "{s}" else "{any}",
        else => "{any}",
    };
}

test {
    std.testing.refAllDecls(@This());
}
