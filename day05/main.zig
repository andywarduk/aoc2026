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
    try aoc.printAnswers(init, try part1(gpa, input), try part2(gpa, input));
}

pub fn part1(allocator: Allocator, input: []const InputEnt) !u64 {
    const buttons = input[0];
    const NumMap = std.AutoHashMap(u64, void);
    var number_set = NumMap.init(allocator);
    defer number_set.deinit();

    try push_buttons1(&number_set, buttons, 1, 0);

    var answer: u64 = 0;

    var iter = number_set.keyIterator();
    while (iter.next()) |entry| {
        answer += entry.*;
    }

    return answer;
}

fn push_buttons1(number_set: *std.AutoHashMap(u64, void), buttons: []const Operation, depth: u64, start_acc: u64) !void {
    for (buttons) |op| {
        const acc = try op.exec(start_acc);

        if (depth < 3) {
            try push_buttons1(number_set, buttons, depth + 1, acc);
        } else {
            try number_set.put(acc, {});
        }
    }
}

pub fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
    const buttons = input[0];
    const NumMap = std.AutoHashMap(u64, void);
    var number_set = NumMap.init(allocator);
    defer number_set.deinit();

    try push_buttons2(&number_set, buttons, 0);

    var answer: u64 = 0;

    var iter = number_set.keyIterator();
    while (iter.next()) |entry| {
        answer += entry.*;
    }

    return answer;
}

fn push_buttons2(number_set: *std.AutoHashMap(u64, void), buttons: []const Operation, start_acc: u64) !void {
    for (buttons) |op| {
        const acc = try op.exec(start_acc);

        if (acc > 9999) continue;
        if (acc == start_acc) continue;
        if (number_set.contains(acc)) continue;

        try number_set.put(acc, {});

        try push_buttons2(number_set, buttons, acc);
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

    fn exec(self: Operation, acc: u64) !u64 {
        return switch (self) {
            .append => |num| acc * 10 + num,
            .multiply => |num| acc * num,
            .divide => |num| acc / num,
            .replace => |r| {
                var buffer: [20]u8 = undefined;
                const str = try std.fmt.bufPrint(&buffer, "{}", .{acc});
                std.mem.replaceScalar(u8, str, r.from + 0x30, r.to + 0x30);
                return std.fmt.parseInt(u64, str, 10);
            },
            .octal => {
                var buffer: [20]u8 = undefined;
                const octal_str = try std.fmt.bufPrint(&buffer, "{o}", .{acc});
                return std.fmt.parseInt(u64, octal_str, 10);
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
            try operations.append(allocator, .{ .divide = num });
        } else if (std.mem.indexOf(u8, trimmed, "->") != null) {
            var parts = std.mem.splitSequence(u8, trimmed, "->");
            const from = try std.fmt.parseInt(u8, parts.next() orelse return error.InvalidInput, 10);
            const to = try std.fmt.parseInt(u8, parts.next() orelse return error.InvalidInput, 10);
            try operations.append(allocator, .{ .replace = .{ .from = from, .to = to } });
        } else {
            const num = try std.fmt.parseInt(u64, trimmed, 10);
            try operations.append(allocator, .{ .append = num });
        }
    }

    return operations.toOwnedSlice(allocator);
}

// Tests

test {
    _ = @import("tests.zig");
}
