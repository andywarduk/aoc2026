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
    const p2 = try part2(gpa, input, part2_addition);
    defer gpa.free(p2);

    // Run parts
    try aoc.printAnswers(init, p1, p2);
}

pub fn part1(allocator: Allocator, input: Input) ![]u8 {
    // Start key material array
    var key_material: std.ArrayList(u8) = .empty;
    defer key_material.deinit(allocator);

    try key_material.appendSlice(allocator, input.seed);

    // Loop start
    var in_pos: usize = 0;
    var in_len: usize = 1;

    while (key_material.items.len < input.start - 1 + input.len) {
        // Make sure there is room for the additional characters
        try key_material.ensureUnusedCapacity(allocator, in_len);

        // Get the characters to add
        var add = std.mem.reverseIterator(key_material.items[in_pos .. in_pos + in_len]);

        // Add the characters
        while (add.next()) |c| {
            key_material.appendAssumeCapacity(c);
        }

        // Move to next
        in_pos += 1;
        in_len += 1;
    }

    // Return the answer
    const answer = try allocator.dupe(u8, key_material.items[input.start - 1 .. input.start - 1 + input.len]);

    return answer;
}

pub const part2_addition = 100_000_000_000_000;

pub fn part2(allocator: Allocator, input: Input, addition: u64) ![]u8 {
    // Create the answer array
    const answer = try allocator.alloc(u8, input.len);

    // Get starting position
    const start_pos = input.start + addition;

    // Loop for required length
    for (answer, 0..) |*c, i| {
        var next = start_pos + i;

        // Work backwards until we reach a position in the seed string
        while (next > input.seed.len) {
            next = calcChar(next, input.seed.len);
        }

        // Add character to answer
        c.* = input.seed[next - 1];
    }

    // Return the answer
    return answer;
}

fn calcChar(pos: u64, seed_len: u64) u64 {
    // Calculate the position minus the seed string length
    const tpos = pos - seed_len - 1;

    // Calculate the triangular number root as an integer
    const tn: u64 = (std.math.sqrt((tpos * 8) + 1) - 1) / 2;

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

pub const Input = struct {
    seed: []const u8,
    start: u64,
    len: u64,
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
    const start = try std.fmt.parseInt(u64, l2_split.next().?, 10);

    const l3 = lines.next().?;
    var l3_split = std.mem.splitScalar(u8, l3, ' ');
    _ = l3_split.next();
    _ = l3_split.next();
    const len = try std.fmt.parseInt(u64, l3_split.next().?, 10);

    return .{ .seed = seed, .start = start, .len = len };
}

// Tests

test {
    _ = @import("tests.zig");
}
