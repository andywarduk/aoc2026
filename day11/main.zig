const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 11;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLines(gpa, text, inputTransform);
    defer gpa.free(input);

    // Run parts
    try aoc.printAnswers(init, part1(input, 2026), try part2(gpa, input, 2026));
}

pub fn part1(input: []const InputEnt, start_acc: i64) i64 {
    var acc = start_acc;

    for (input) |instruction| {
        std.debug.print("before {}\n", .{acc});
        if (instruction.condition) |condition| {
            switch (condition.op) {
                .gt => if (acc <= condition.lit) continue,
                .lt => if (acc >= condition.lit) continue,
            }
        }

        const left = switch (instruction.left) {
            .acc => acc,
            .lit => |lit| lit,
        };

        const right = switch (instruction.right) {
            .acc => acc,
            .lit => |lit| lit,
        };
        std.debug.print("{} {}\n", .{ left, right });

        acc = switch (instruction.op) {
            .add => left + right,
            .sub => left - right,
        };

        std.debug.print("acc {}\n", .{acc});
    }

    return acc;
}

const WorkEnt = struct {
    ins: usize,
    acc: i64,
};

pub fn part2(allocator: Allocator, input: []const InputEnt, target: i64) !i64 {
    var work: std.Deque(WorkEnt) = .empty;
    defer work.deinit(allocator);

    try work.pushBack(allocator, WorkEnt{ .ins = input.len - 1, .acc = target });

    while (work.popFront()) |work_item| {
        const instruction = input[work_item.ins];

        const left: ?i64 = switch (instruction.left) {
            .acc => null,
            .lit => |lit| lit,
        };

        const right: ?i64 = switch (instruction.right) {
            .acc => null,
            .lit => |lit| lit,
        };

        const prev_acc: i64 = switch (instruction.op) {
            .add => if (left) |l| work_item.acc - l else work_item.acc - right.?,
            .sub => if (left) |l| l - work_item.acc else work_item.acc + right.?,
        };

        if (instruction.condition) |condition| {
            var prev_taken = false;
            var not_taken = false;

            switch (condition.op) {
                .gt => {
                    if (prev_acc > condition.lit) {
                        prev_taken = true;
                    }
                    if (work_item.acc > condition.lit) {
                        not_taken = true;
                    }
                },
                .lt => {
                    if (prev_acc < condition.lit) {
                        prev_taken = true;
                    }
                    if (work_item.acc < condition.lit) {
                        not_taken = true;
                    }
                },
            }

            if (!not_taken) {
                // Path where condition does not match
                if (work_item.ins == 0) {
                    std.debug.print("answer {}\n", .{work_item.acc});
                } else {
                    try work.pushBack(allocator, WorkEnt{ .ins = work_item.ins - 1, .acc = work_item.acc });
                }
            }

            if (!prev_taken) continue;
        }

        // Path with no condition or condition true
        if (work_item.ins == 0) {
            std.debug.print("answer {}\n", .{prev_acc});
        } else {
            try work.pushBack(allocator, WorkEnt{ .ins = work_item.ins - 1, .acc = prev_acc });
        }
    }

    return 0; // TODO
}

// Input parsing

const Value = union(enum) {
    acc,
    lit: i64,
};

const Operator = enum {
    add,
    sub,
};

const Condition = struct {
    op: CondOp,
    lit: i64,
};

const CondOp = enum {
    gt,
    lt,
};

const Instruction = struct {
    left: Value,
    op: Operator,
    right: Value,
    condition: ?Condition,
};

pub const InputEnt = Instruction;

pub fn inputTransform(line: []const u8) !InputEnt {
    var split = std.mem.splitScalar(u8, line, ' ');

    _ = split.next();
    _ = split.next();

    const left_str = split.next().?;
    const op_str = split.next().?;
    const right_str = split.next().?;

    const left: Value = if (std.mem.eql(u8, left_str, "acc"))
        .acc
    else
        .{ .lit = try std.fmt.parseInt(i64, left_str, 10) };

    const op: Operator = if (std.mem.eql(u8, op_str, "+"))
        .add
    else if (std.mem.eql(u8, op_str, "-"))
        .sub
    else
        return error.InvalidChar;

    const right: Value = if (std.mem.eql(u8, right_str, "acc"))
        .acc
    else
        .{ .lit = try std.fmt.parseInt(i64, right_str, 10) };

    var condition: ?Condition = null;

    if (split.next()) |_| {
        _ = split.next();

        const condop_str = split.next().?;
        const condop_lit = split.next().?;

        const condop: CondOp = if (std.mem.eql(u8, condop_str, ">"))
            .gt
        else if (std.mem.eql(u8, condop_str, "<"))
            .lt
        else
            return error.InvalidChar;

        const lit = try std.fmt.parseInt(i64, condop_lit, 10);

        condition = Condition{ .op = condop, .lit = lit };
    }

    return Instruction{ .left = left, .op = op, .right = right, .condition = condition };
}

// Tests

test {
    _ = @import("tests.zig");
}
