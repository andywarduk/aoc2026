//! Input loading and parsing helpers.

const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const max_input_size = 64 * 1024 * 1024;

/// Reads `inputs/dayNN.txt` (falling back to `../inputs/dayNN.txt`).
/// Caller owns the returned memory.
pub fn read(io: Io, gpa: Allocator, day: u8) ![]u8 {
    var name_buf: [32]u8 = undefined;
    const name = try std.fmt.bufPrint(&name_buf, "inputs/day{d:0>2}.txt", .{day});
    const cwd = Io.Dir.cwd();

    return cwd.readFileAlloc(io, name, gpa, .limited(max_input_size)) catch |err| switch (err) {
        error.FileNotFound => {
            var up_buf: [36]u8 = undefined;
            const up = try std.fmt.bufPrint(&up_buf, "../{s}", .{name});
            return cwd.readFileAlloc(io, up, gpa, .limited(max_input_size)) catch |err2| {
                std.log.err("unable to read {s}: {t} (run ./GetInput.sh {d})", .{ name, err2, day });
                return err2;
            };
        },
        else => return err,
    };
}

/// Iterator over the non-empty lines of a buffer, with any trailing '\r' removed.
pub const LineIterator = struct {
    inner: std.mem.SplitIterator(u8, .scalar),

    pub fn next(self: *LineIterator) ?[]const u8 {
        while (self.inner.next()) |raw| {
            const line = std.mem.trimEnd(u8, raw, "\r");
            if (line.len != 0) return line;
        }
        return null;
    }
};

/// Returns an iterator over the non-empty lines of `text`.
pub fn lines(text: []const u8) LineIterator {
    return .{ .inner = std.mem.splitScalar(u8, text, '\n') };
}

/// Returns the type a transform function produces, unwrapping any error union.
fn TransformResult(comptime transform: anytype) type {
    const R = @typeInfo(@TypeOf(transform)).@"fn".return_type.?;
    return switch (@typeInfo(R)) {
        .error_union => |eu| eu.payload,
        else => R,
    };
}

/// Applies `transform` to each non-empty line of `text`, collecting the results.
/// `transform` may return either `T` or `!T`. Caller owns the returned slice.
pub fn parseLines(
    gpa: Allocator,
    text: []const u8,
    comptime transform: anytype,
) ![]TransformResult(transform) {
    const T = TransformResult(transform);
    var list: std.ArrayList(T) = .empty;
    errdefer list.deinit(gpa);

    var it = lines(text);
    while (it.next()) |line| {
        const R = @typeInfo(@TypeOf(transform)).@"fn".return_type.?;
        const value = if (@typeInfo(R) == .error_union) try transform(line) else transform(line);
        try list.append(gpa, value);
    }

    return list.toOwnedSlice(gpa);
}

pub fn parseLinesWithAllocator(
    gpa: Allocator,
    text: []const u8,
    comptime transform: anytype,
) ![]TransformResult(transform) {
    const T = TransformResult(transform);
    var list: std.ArrayList(T) = .empty;
    errdefer {
        for (list.items) |*item| freeItem(gpa, item);
        list.deinit(gpa);
    }

    var it = lines(text);
    while (it.next()) |line| {
        const R = @typeInfo(@TypeOf(transform)).@"fn".return_type.?;
        const value = if (@typeInfo(R) == .error_union) try transform(gpa, line) else transform(gpa, line);
        var v = value;
        errdefer freeItem(gpa, &v);
        try list.append(gpa, v);
    }

    return list.toOwnedSlice(gpa);
}

/// Frees one item produced by a `parseLinesWithAllocator` transform: calls
/// `deinit(gpa)` if the item type has one, otherwise treats it as a slice.
fn freeItem(gpa: Allocator, item: anytype) void {
    const T = @TypeOf(item.*);
    switch (@typeInfo(T)) {
        .@"struct", .@"union", .@"enum", .@"opaque" => if (@hasDecl(T, "deinit")) {
            item.deinit(gpa);
        } else @compileError("transform result type " ++ @typeName(T) ++ " needs a deinit(Allocator) method"),
        .pointer => gpa.free(item.*),
        else => @compileError("cannot free transform result type " ++ @typeName(T)),
    }
}

/// Frees a slice returned by `parseLinesWithAllocator`, including each item.
pub fn freeInput(gpa: Allocator, input: anytype) void {
    for (input) |*item| freeItem(gpa, @constCast(item));
    gpa.free(input);
}

/// Returns the first non-empty line of `text`.
pub fn firstLine(text: []const u8) ![]const u8 {
    var it = lines(text);
    return it.next() orelse error.NoInputLine;
}

test "lines skips blanks and strips CR" {
    var it = lines("a\r\n\nb\n");
    try std.testing.expectEqualStrings("a", it.next().?);
    try std.testing.expectEqualStrings("b", it.next().?);
    try std.testing.expect(it.next() == null);
}

fn parseNum(line: []const u8) !u32 {
    return std.fmt.parseInt(u32, line, 10);
}

test "parseLines" {
    const gpa = std.testing.allocator;
    const nums = try parseLines(gpa, "1\n2\n3\n", parseNum);
    defer gpa.free(nums);
    try std.testing.expectEqualSlices(u32, &.{ 1, 2, 3 }, nums);
}
