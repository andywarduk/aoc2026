const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 4;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLines(gpa, text, inputTransform);
    defer gpa.free(input);

    // Run parts
    try aoc.printAnswers(init, try part1(gpa, input), try part2(gpa, input));
}

pub fn part1(allocator: Allocator, input: []const InputEnt) !u64 {
    var answer: u64 = 0;

    for (input) |ent| {
        answer += try calccost(allocator, ent);
    }

    return answer;
}

pub fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
    const concatenated = try std.mem.concat(allocator, u8, input);
    defer allocator.free(concatenated);

    return calccost(allocator, concatenated);
}

fn calccost(allocator: Allocator, ent: InputEnt) !u64 {
    var cost: u64 = ent.len;

    for (1..ent.len) |try_cost| {
        if (try cancover(allocator, ent, try_cost)) {
            cost = try_cost;
            break;
        }
    }

    return cost;
}

fn cancover(allocator: Allocator, ent: InputEnt, cost: usize) !bool {
    const pattern = try allocator.alloc(u8, cost);
    defer allocator.free(pattern);
    @memcpy(pattern, ent[0..cost]);

    var start = cost;

    while (start < ent.len) {
        const len = @min(cost, ent.len - start);
        const seg = ent[start .. start + len];

        for (0..len) |i| {
            if (seg[i] != pattern[i]) {
                if (pattern[i] == '?') {
                    pattern[i] = seg[i];
                } else if (seg[i] != '?') {
                    return false;
                }
            }
        }

        start += cost;
    }

    return true;
}

// Input parsing

pub const InputEnt = []const u8;

pub fn inputTransform(line: []const u8) !InputEnt {
    return line;
}

// Tests

test {
    _ = @import("tests.zig");
}
