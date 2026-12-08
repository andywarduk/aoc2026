const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 8;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try parseInput(text);

    const p1 = try part1(gpa, input);
    defer gpa.free(p1);

    const p2 = try part2(gpa, input, 100000000000000);
    defer gpa.free(p2);

    // Run parts
    try aoc.printAnswers(init, p1, p2);
}

pub fn part1(allocator: Allocator, input: Input) ![]u8 {
    var key_material: std.ArrayList(u8) = .empty;

    try key_material.appendSlice(allocator, input.seed);
    defer key_material.deinit(allocator);

    var in_pos: usize = 0;
    var in_len: usize = 1;

    while (in_pos < input.start + input.len) {
        try key_material.ensureUnusedCapacity(allocator, in_len);

        var add = std.mem.reverseIterator(key_material.items[in_pos .. in_pos + in_len]);
        while (add.next()) |c| {
            try key_material.append(allocator, c);
        }

        in_pos += 1;
        in_len += 1;
    }

    return try allocator.dupe(u8, key_material.items[input.start - 1 .. input.start - 1 + input.len]);
}

pub fn part2(allocator: Allocator, input: Input, addition: u64) ![]u8 {
    var answer: std.ArrayList(u8) = .empty;
    defer answer.deinit(allocator);

    const seed_len: f64 = @floatFromInt(input.seed.len);
    var c: f64 = @floatFromInt(input.start);
    c += @floatFromInt(addition);

    for (0..input.len) |_| {
        std.debug.print("==== c {} ====\n", .{c});

        var next = c;
        while (next > seed_len) {
            next = calcChar(next, seed_len);
        }

        const idx: usize = @intFromFloat(next);
        try answer.append(allocator, input.seed[idx - 1]);

        c += 1.0;
    }

    return try allocator.dupe(u8, answer.items);
}

fn calcChar(c_pos: f64, seed_len: f64) f64 {
    const c = c_pos - seed_len - 1;
    std.debug.print("== c_pos {} -> c {} ==\n", .{ c_pos, c });
    const tr = (@sqrt((c * 8) + 1) - 1) / 2;
    std.debug.print("c {} triangle root is {}\n", .{ c, tr });
    const tn = std.math.floor(tr);
    const tns = (tn * (tn + 1)) / 2;
    std.debug.print("triangle number is {} -> {}\n", .{ tn, tns });
    const step = tn + 1;
    const offset = c - tns + 1;
    std.debug.print("character {} of step {}\n", .{ offset, step });
    const origin = step + (step - offset);
    std.debug.print("origin pos {}\n", .{origin});

    return origin;
}

// Input parsing

const Input = struct {
    seed: []const u8,
    start: usize,
    len: usize,
};

pub fn parseInput(text: []const u8) !Input {
    var lines = std.mem.splitScalar(u8, text, '\n');

    const l1 = lines.next().?;
    var l1_split = std.mem.splitScalar(u8, l1, ' ');
    _ = l1_split.next();
    const seed = l1_split.next().?;

    const l2 = lines.next().?;
    var l2_split = std.mem.splitScalar(u8, l2, ' ');
    _ = l2_split.next();
    _ = l2_split.next();
    const start = try std.fmt.parseInt(usize, l2_split.next().?, 10);

    const l3 = lines.next().?;
    var l3_split = std.mem.splitScalar(u8, l3, ' ');
    _ = l3_split.next();
    _ = l3_split.next();
    const len = try std.fmt.parseInt(usize, l3_split.next().?, 10);

    return .{ .seed = seed, .start = start, .len = len };
}

// Tests

test {
    _ = @import("tests.zig");
}
