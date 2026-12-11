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

        acc = switch (instruction.op) {
            .add => left + right,
            .sub => left - right,
        };
    }

    return acc;
}

const Interval = struct {
    lo: i64, // inclusive range of acc values
    hi: i64,
    count: i64, // starting values that reach each acc in the range
};

const Affine = struct { sign: i64, offset: i64 };

fn affine(v: Value) Affine {
    return switch (v) {
        .acc => .{ .sign = 1, .offset = 0 },
        .lit => |lit| .{ .sign = 0, .offset = lit },
    };
}

pub fn part2(allocator: Allocator, input: []const InputEnt, target: i64) !i64 {
    // Create intervals array list
    var intervals: std.ArrayList(Interval) = .empty;
    defer intervals.deinit(allocator);

    // Create next intervals array list
    var next: std.ArrayList(Interval) = .empty;
    defer next.deinit(allocator);

    // Start with single interval spanning i64 range
    try intervals.append(allocator, .{ .lo = std.math.minInt(i64), .hi = std.math.maxInt(i64), .count = 1 });

    for (input) |instruction| {
        // New acc = sign * acc + offset
        const l = affine(instruction.left);
        const r = affine(instruction.right);

        const sign: i64, const offset: i64 = switch (instruction.op) {
            .add => .{ l.sign + r.sign, l.offset + r.offset },
            .sub => .{ l.sign - r.sign, l.offset - r.offset },
        };

        std.debug.assert(sign == 1 or sign == -1);

        // Clear the next array list
        next.clearRetainingCapacity();

        // Loop all intervals
        for (intervals.items) |iv| {
            // Part of the range where the instruction runs
            var lo = iv.lo;
            var hi = iv.hi;

            // Adjust range for condition
            if (instruction.condition) |cond| {
                switch (cond.op) {
                    .gt => lo = @max(lo, cond.lit +| 1),
                    .lt => hi = @min(hi, cond.lit -| 1),
                }
            }

            if (lo > hi) {
                // This instruction's condition is never true for this range
                try next.append(allocator, iv);
                continue;
            }

            // Parts where the condition fails pass through unchanged
            if (iv.lo < lo) try next.append(allocator, .{ .lo = iv.lo, .hi = lo -| 1, .count = iv.count });
            if (hi < iv.hi) try next.append(allocator, .{ .lo = hi +| 1, .hi = iv.hi, .count = iv.count });

            // Adjust range by performing the operation
            const a = sign *| lo +| offset;
            const b = sign *| hi +| offset;
            try next.append(allocator, .{ .lo = @min(a, b), .hi = @max(a, b), .count = iv.count });
        }

        // Merge overlapping ranges, summing their counts
        try normalise(allocator, next.items, &intervals);
    }

    // Find the range(s) with the target and report the total number of inputs that reached it
    var total: i64 = 0;

    for (intervals.items) |iv| {
        if (iv.lo <= target and target <= iv.hi) total += iv.count;
    }

    return total;
}

const Event = struct { at: i64, delta: i64 };

fn normalise(allocator: Allocator, in: []const Interval, out: *std.ArrayList(Interval)) !void {
    // Sort the incoming intervals' start and end values
    var events: std.ArrayList(Event) = .empty;
    defer events.deinit(allocator);

    for (in) |iv| {
        try events.append(allocator, .{ .at = iv.lo, .delta = iv.count });
        try events.append(allocator, .{ .at = iv.hi +| 1, .delta = -iv.count });
    }

    std.mem.sort(Event, events.items, {}, struct {
        fn lessThan(_: void, a: Event, b: Event) bool {
            return a.at < b.at;
        }
    }.lessThan);

    // Clear the out interval array list
    out.clearRetainingCapacity();

    var count: i64 = 0;

    // Loop interval start and end points
    for (events.items[0 .. events.items.len - 1], events.items[1..]) |ev, next_ev| {
        count += ev.delta;

        // Wait until every event at this position is applied
        if (count == 0 or next_ev.at == ev.at) continue;

        if (out.items.len > 0) {
            const last = &out.items[out.items.len - 1];

            // Need to combine this range?
            if (last.hi +| 1 == ev.at and last.count == count) {
                // Yes
                last.hi = next_ev.at - 1;
                continue;
            }
        }

        // Add out range
        try out.append(allocator, .{ .lo = ev.at, .hi = next_ev.at - 1, .count = count });
    }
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
