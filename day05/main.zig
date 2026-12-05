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
    // Get the buttons from the first line of input
    if (input.len == 0) return error.InvalidInput;
    const buttons = input[0];

    // Use a hash set to track the numbers that can be reached by pressing 3 buttons
    var number_set: NumSet1 = .empty;
    defer number_set.deinit(allocator);

    // Recursively push all combinations of 3 buttons, adding the results to the set
    try pushButtons1(allocator, &number_set, buttons, 1, 0);

    // Sum the reachable numbers
    var answer: u64 = 0;

    var iter = number_set.keyIterator();
    while (iter.next()) |entry| {
        answer += entry.*;
    }

    return answer;
}

fn pushButtons1(allocator: Allocator, number_set: *NumSet1, buttons: []const Operation, depth: u64, start_acc: u64) !void {
    // Loop through the buttons
    for (buttons) |op| {
        // Execute the button operation
        const acc = try op.exec(start_acc);

        // If we haven't pushed 3 buttons yet, recurse to push another button
        if (depth < 3) {
            try pushButtons1(allocator, number_set, buttons, depth + 1, acc);
        } else {
            // If we've pushed 3 buttons, add the result to the set
            try number_set.put(allocator, acc, {});
        }
    }
}

const cutoff = 10_000;
const NumSet2 = std.StaticBitSet(cutoff);

pub fn part2(input: []const InputEnt) !u64 {
    // Get the buttons from the first line of input
    if (input.len == 0) return error.InvalidInput;
    const buttons = input[0];

    // Use a bitset to track the numbers that can be reached by pressing any number of buttons, up to a cutoff
    var number_set: NumSet2 = .empty;

    // Create a stack to hold the numbers to explore
    var stack_buffer: [cutoff]u16 = undefined;
    var stack: std.ArrayList(u16) = .initBuffer(&stack_buffer);

    // Start the search from 0
    number_set.set(0);
    stack.appendAssumeCapacity(0);

    // Loop until there are no more numbers to explore
    while (stack.pop()) |start_acc| {
        for (buttons) |op| {
            // Execute the button operation
            const acc = op.exec(start_acc) catch continue;

            // If the result is above the cutoff or already in the set, skip it
            if (acc >= cutoff) continue;
            if (number_set.isSet(acc)) continue;

            // Add the result to the set and push it onto the stack to explore further
            number_set.set(acc);
            stack.appendAssumeCapacity(@intCast(acc));
        }
    }

    // Sum the reachable numbers
    var answer: u64 = 0;

    var iter = number_set.iterator(.{});
    while (iter.next()) |num| {
        answer += num;
    }

    return answer;
}

// Input parsing

pub const Operation = union(enum) {
    append: u64,
    multiply: u64,
    divide: u64,
    replace: struct {
        from: u8,
        to: u8,
    },
    octal,
    backspace,

    pub fn exec(self: Operation, acc: u64) error{Overflow}!u64 {
        return switch (self) {
            .append => |num| try std.math.add(u64, try std.math.mul(u64, acc, 10), num),
            .multiply => |num| try std.math.mul(u64, acc, num),
            .divide => |num| acc / num,
            .replace => |r| {
                // Walk the decimal digits from least significant, swapping `from` for `to`
                var result: u64 = 0;
                var rest = acc;
                var place: u64 = 1;

                while (true) {
                    var digit = rest % 10;
                    if (digit == r.from) digit = r.to;

                    const add = try std.math.mul(u64, digit, place);
                    result = try std.math.add(u64, result, add);

                    rest /= 10;
                    if (rest == 0) break;
                    place *= 10; // Can't overflow: rest > 0 means acc has another digit, so place <= 10^19
                }

                return result;
            },
            .octal => {
                // Read the octal digits of acc as if they were decimal digits
                var result: u64 = 0;
                var rest = acc;
                var place: u64 = 1;

                while (true) {
                    const digit = rest % 8;

                    const add = try std.math.mul(u64, digit, place);
                    result = try std.math.add(u64, result, add);

                    rest /= 8;
                    if (rest == 0) break;
                    place = try std.math.mul(u64, place, 10); // Can overflow: u64 has up to 22 octal digits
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
