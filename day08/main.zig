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

    // Part 1
    const p1 = try part1(gpa, input);
    defer gpa.free(p1);

    // Part 2
    const p2 = try part2(gpa, input, 100000000000000);
    defer gpa.free(p2);

    // Run parts
    try aoc.printAnswers(init, p1, p2);
}

pub fn part1(allocator: Allocator, input: Input) ![]u8 {
    // Start key material array
    var key_material: std.ArrayList(u8) = .empty;

    try key_material.appendSlice(allocator, input.seed);
    defer key_material.deinit(allocator);

    // Loop start
    var in_pos: usize = 0;
    var in_len: usize = 1;

    while (in_pos < input.start + input.len) {
        // Make sure there is room for the additional characters
        try key_material.ensureUnusedCapacity(allocator, in_len);

        // Get the characters to add
        var add = std.mem.reverseIterator(key_material.items[in_pos .. in_pos + in_len]);

        // Add the characters
        while (add.next()) |c| {
            try key_material.append(allocator, c);
        }

        // Move to next
        in_pos += 1;
        in_len += 1;
    }

    // Return the answer
    return try allocator.dupe(u8, key_material.items[input.start - 1 .. input.start - 1 + input.len]);
}

pub fn part2(allocator: Allocator, input: Input, addition: u64) ![]u8 {
    // Create the answer array
    var answer: std.ArrayList(u8) = .empty;
    defer answer.deinit(allocator);

    // Get seed length s a float
    const seed_len: f64 = @floatFromInt(input.seed.len);

    // Get starting position as a float
    var pos: f64 = @floatFromInt(input.start);

    // Add the start offset
    pos += @floatFromInt(addition);

    // Loop for required length
    for (0..input.len) |_| {
        // Work backwards until we reach a position in the seed string
        var next = pos;
        while (next > seed_len) {
            next = calcChar(next, seed_len);
        }

        // Convert position to integer
        const idx: usize = @intFromFloat(next);

        // Get the character in the seed string
        try answer.append(allocator, input.seed[idx - 1]);

        // Move to next position
        pos += 1;
    }

    // Return the answer
    return try allocator.dupe(u8, answer.items);
}

fn calcChar(pos: f64, seed_len: f64) f64 {
    // Calculate the position minus the seed string length
    const tpos = pos - seed_len - 1;

    // Calculate the triangular number root
    const tr = (@sqrt((tpos * 8) + 1) - 1) / 2;

    // Calculate the triangular number root as an integer (index)
    const tn = std.math.floor(tr);

    // Calculate the triangle number from the triangular number index
    const tns = (tn * (tn + 1)) / 2;

    // Calculate which step produced this number
    const step = tn + 1;

    // Calculate the offset in to the character addition that produced this character
    const offset = tpos - tns + 1;

    // Calculate the origin character
    const origin = step + (step - offset);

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
