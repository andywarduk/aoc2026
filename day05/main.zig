const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 5;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLinesWithAllocator(gpa, text, inputTransform);
    defer aoc.input.freeInput(gpa, input);

    // Run parts
    try aoc.printAnswers(init, try part1(gpa, input), try part2(input));
}

const NumSet1 = std.AutoHashMapUnmanaged(u64, void);

pub fn part1(allocator: Allocator, input: []const InputEnt) !u64 {
    if (input.len == 0) return error.InvalidInput;
    const buttons = input[0];

    var number_set: NumSet1 = .empty;
    defer number_set.deinit(allocator);

    try pushButtons1(allocator, &number_set, buttons, 1, 0);

    var answer: u64 = 0;

    var iter = number_set.keyIterator();
    while (iter.next()) |entry| {
        answer += entry.*;
    }

    return answer;
}

fn pushButtons1(allocator: Allocator, number_set: *NumSet1, buttons: []const Operation, depth: u64, start_acc: u64) !void {
    for (buttons) |op| {
        const acc = try op.exec(start_acc);

        if (depth < 3) {
            try pushButtons1(allocator, number_set, buttons, depth + 1, acc);
        } else {
            try number_set.put(allocator, acc, {});
        }
    }
}

const max_value = 9999;
const NumSet2 = std.StaticBitSet(max_value + 1);

pub fn part2(input: []const InputEnt) !u64 {
    if (input.len == 0) return error.InvalidInput;
    const buttons = input[0];

    var number_set: NumSet2 = .empty;

    try pushButtons2(&number_set, buttons, 0);

    var answer: u64 = 0;

    var iter = number_set.iterator(.{});
    while (iter.next()) |num| {
        answer += num;
    }

    return answer;
}

fn pushButtons2(number_set: *NumSet2, buttons: []const Operation, start_acc: u64) !void {
    for (buttons) |op| {
        // An overflowed result would be > max_value anyway, so skip it like any other out-of-range value
        const acc = op.exec(start_acc) catch continue;

        if (acc > max_value) continue;
        if (number_set.isSet(acc)) continue;

        number_set.set(acc);

        try pushButtons2(number_set, buttons, acc);
    }
}

// Input parsing

const Operation = union(enum) {
    append: u64,
    multiply: u64,
    divide: u64,
    replace: struct {
        from: u8,
        to: u8,
    },
    octal,
    backspace,

    fn exec(self: Operation, acc: u64) error{Overflow}!u64 {
        return switch (self) {
            .append => |num| try std.math.add(u64, try std.math.mul(u64, acc, 10), num),
            .multiply => |num| try std.math.mul(u64, acc, num),
            .divide => |num| acc / num,
            .replace => |r| {
                // Walk the decimal digits from least significant, swapping `from` for `to`
                var result: u64 = 0;
                var place: u64 = 1;
                var rest = acc;
                while (true) {
                    var digit = rest % 10;
                    if (digit == r.from) digit = r.to;
                    result = try std.math.add(u64, result, try std.math.mul(u64, digit, place));
                    rest /= 10;
                    if (rest == 0) break;
                    place *= 10; // Can't overflow: rest > 0 means acc has another digit, so place <= 10^19
                }
                return result;
            },
            .octal => {
                // Read the octal digits of acc as if they were decimal digits
                var result: u64 = 0;
                var place: u64 = 1;
                var rest = acc;
                while (true) {
                    result = try std.math.add(u64, result, try std.math.mul(u64, rest % 8, place));
                    rest /= 8;
                    if (rest == 0) break;
                    place = try std.math.mul(u64, place, 10); // Can overflow: up to 22 octal digits
                }
                return result;
            },
            .backspace => acc / 10,
        };
    }
};

pub const InputEnt = []const Operation;

pub fn inputTransform(allocator: Allocator, line: []const u8) !InputEnt {
    var operations: std.ArrayList(Operation) = .empty;
    errdefer operations.deinit(allocator);

    var tokens = std.mem.tokenizeScalar(u8, line, ' ');
    while (tokens.next()) |token| {
        const trimmed = std.mem.trim(u8, token, "[]");

        if (std.mem.eql(u8, trimmed, "oct")) {
            try operations.append(allocator, .octal);
        } else if (std.mem.eql(u8, trimmed, "bksp")) {
            try operations.append(allocator, .backspace);
        } else if (std.mem.startsWith(u8, trimmed, "*")) {
            const num = try std.fmt.parseInt(u64, trimmed[1..], 10);
            try operations.append(allocator, .{ .multiply = num });
        } else if (std.mem.startsWith(u8, trimmed, "/")) {
            const num = try std.fmt.parseInt(u64, trimmed[1..], 10);
            if (num == 0) return error.InvalidInput;
            try operations.append(allocator, .{ .divide = num });
        } else if (std.mem.indexOf(u8, trimmed, "->")) |pos| {
            const from = try parseDigit(trimmed[0..pos]);
            const to = try parseDigit(trimmed[pos + 2 ..]);
            try operations.append(allocator, .{ .replace = .{ .from = from, .to = to } });
        } else {
            const num = try std.fmt.parseInt(u64, trimmed, 10);
            try operations.append(allocator, .{ .append = num });
        }
    }

    return operations.toOwnedSlice(allocator);
}

fn parseDigit(str: []const u8) !u8 {
    const digit = try std.fmt.parseInt(u8, str, 10);
    if (digit > 9) return error.InvalidInput;
    return digit;
}

// Tests

test {
    _ = @import("tests.zig");
}
