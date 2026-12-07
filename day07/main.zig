const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 7;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLines(gpa, text, inputTransform);
    defer gpa.free(input);

    // Run parts
    const p1 = try part1(gpa, input);
    defer gpa.free(p1);

    const p2 = try part2(gpa, input);
    defer gpa.free(p2);

    try aoc.printAnswers(init, p1, p2);
}

pub fn part1(allocator: Allocator, input: []const InputEnt) ![]u8 {
    // Build input map
    var input_map: std.StringHashMapUnmanaged(Locator) = .empty;
    defer input_map.deinit(allocator);

    for (input) |input_ent| {
        try input_map.put(allocator, input_ent.name, input_ent.locator);
    }

    // Find the shovel
    const coord = part1Resolve("SHOVEL", input_map);

    return std.fmt.allocPrint(allocator, "{},{}", .{ coord.x, coord.y });
}

fn part1Resolve(name: []const u8, map: std.StringHashMapUnmanaged(Locator)) Coord {
    const ent = map.get(name).?;

    switch (ent) {
        .position => |coord| {
            return coord;
        },
        .offset => |offset| {
            const from = part1Resolve(offset.from, map);
            const coord: Coord = .{ .x = from.x + offset.offset.x, .y = from.y + offset.offset.y };
            return coord;
        },
        .between => |between| {
            const a = part1Resolve(between.a, map);
            const b = part1Resolve(between.b, map);
            const x = @min(a.x, b.x) + @as(i32, @intCast(@abs(a.x - b.x) / 2));
            const y = @min(a.y, b.y) + @as(i32, @intCast(@abs(a.y - b.y) / 2));
            const coord: Coord = .{ .x = x, .y = y };
            return coord;
        },
        else => {
            @panic("Invalid operation in part 1");
        },
    }
}

const Part2Map = std.StringHashMapUnmanaged(std.ArrayListUnmanaged(Locator));

pub fn freePart2Map(allocator: Allocator, map: *Part2Map) void {
    var it = map.valueIterator();
    while (it.next()) |v| v.deinit(allocator);
    map.deinit(allocator);
}

pub fn part2(allocator: Allocator, input: []const InputEnt) ![]u8 {
    // Build input map
    var input_map: Part2Map = .empty;
    defer freePart2Map(allocator, &input_map);

    for (input) |input_ent| {
        const locator = input_ent.locator;
        try part2Add(allocator, &input_map, input_ent.name, locator);

        switch (locator) {
            .offset => |offset| {
                // Also insert the reverse
                try part2Add(allocator, &input_map, offset.from, .{ .offset = .{ .from = input_ent.name, .offset = .{ .x = -offset.offset.x, .y = -offset.offset.y } } });
            },
            .between => |between| {
                // Also insert on from
                try part2Add(allocator, &input_map, between.b, .{ .onfrom = .{ .a = between.a, .b = input_ent.name } });
                // Also insert back from
                try part2Add(allocator, &input_map, between.a, .{ .backfrom = .{ .a = input_ent.name, .b = between.b } });
            },
            else => {},
        }
    }

    // Find the X
    var stack: std.StringHashMapUnmanaged(void) = .empty;
    defer stack.deinit(allocator);
    const coord = (try part2Resolve(allocator, "X", input_map, &stack)).?;

    return std.fmt.allocPrint(allocator, "{},{}", .{ coord.x, coord.y });
}

fn part2Add(allocator: Allocator, map: *Part2Map, from: []const u8, locator: Locator) !void {
    var gop = try map.getOrPut(allocator, from);

    if (!gop.found_existing) {
        gop.value_ptr.* = .empty;
    }

    try gop.value_ptr.append(allocator, locator);
}

fn part2Resolve(allocator: Allocator, name: []const u8, map: Part2Map, stack: *std.StringHashMapUnmanaged(void)) !?Coord {
    var coord: ?Coord = null;

    if (!stack.contains(name)) {
        try stack.put(allocator, name, {});

        std.debug.print("Looking at {s}\n", .{name});
        const ent = map.getEntry(name).?;

        for (ent.value_ptr.items) |locator| {
            switch (locator) {
                .position => |pos| {
                    coord = pos;
                    break;
                },
                else => {},
            }
        }

        if (coord == null) {
            for (ent.value_ptr.items) |locator| {
                std.debug.print("  {s} is {f}\n", .{ name, locator });
                switch (locator) {
                    .position => {
                        @panic("Location found but not expected");
                    },
                    .offset => |offset| {
                        if (try part2Resolve(allocator, offset.from, map, stack)) |from| {
                            coord = .{ .x = from.x + offset.offset.x, .y = from.y + offset.offset.y };
                            break;
                        }
                    },
                    .between => |between| {
                        if (try part2Resolve(allocator, between.a, map, stack)) |a| {
                            if (try part2Resolve(allocator, between.b, map, stack)) |b| {
                                const x = @min(a.x, b.x) + @as(i32, @intCast(@abs(a.x - b.x) / 2));
                                const y = @min(a.y, b.y) + @as(i32, @intCast(@abs(a.y - b.y) / 2));
                                coord = .{ .x = x, .y = y };
                                break;
                            }
                        }
                    },
                    .onfrom => |onfrom| {
                        if (try part2Resolve(allocator, onfrom.a, map, stack)) |a| {
                            if (try part2Resolve(allocator, onfrom.b, map, stack)) |b| {
                                const x = 2 * b.x - a.x;
                                const y = 2 * b.y - a.y;
                                coord = .{ .x = x, .y = y };
                                break;
                            }
                        }
                    },
                    .backfrom => |backfrom| {
                        if (try part2Resolve(allocator, backfrom.a, map, stack)) |a| {
                            if (try part2Resolve(allocator, backfrom.b, map, stack)) |b| {
                                const x = 2 * a.x - b.x;
                                const y = 2 * a.y - b.y;
                                coord = .{ .x = x, .y = y };
                                break;
                            }
                        }
                    },
                }
            }
        }

        if (coord != null) {
            std.debug.print("{s} resolved to {},{}\n", .{ name, coord.?.x, coord.?.y });
            // ent.value_ptr.deinit(allocator);
            // ent.value_ptr = .empty;
            // ent.value_ptr.append(.{.position={.coord = coord}});
        } else {
            std.debug.print("{s} not resolved\n", .{name});
        }

        _ = stack.remove(name);
    }

    return coord;
}

// Input parsing

const Coord = struct {
    x: i32,
    y: i32,
};

pub const Locator = union(enum) {
    position: Coord,
    offset: struct {
        offset: Coord,
        from: []const u8,
    },
    between: struct {
        a: []const u8,
        b: []const u8,
    },
    onfrom: struct {
        a: []const u8,
        b: []const u8,
    },
    backfrom: struct {
        a: []const u8,
        b: []const u8,
    },

    pub fn format(self: Locator, writer: *std.Io.Writer) std.Io.Writer.Error!void {
        switch (self) {
            .position => |p| try writer.print("at {},{}", .{ p.x, p.y }),
            .offset => |o| try writer.print("{},{} from {s}", .{ o.offset.x, o.offset.y, o.from }),
            .between => |b| try writer.print("between {s} and {s}", .{ b.a, b.b }),
            .onfrom => |o| try writer.print("on from {s} past {s}", .{ o.a, o.b }),
            .backfrom => |b| try writer.print("back from {s} past {s}", .{ b.a, b.b }),
        }
    }
};

pub const InputEnt = struct {
    name: []const u8,
    locator: Locator,
};

pub fn inputTransform(line: []const u8) !InputEnt {
    var iter = std.mem.splitScalar(u8, line, ' ');

    const name = iter.next().?;
    _ = iter.next();
    const next = iter.next().?;

    var locator: ?Locator = null;

    if (std.mem.eql(u8, next, "at")) {
        locator = .{ .position = try parse_coord(iter.next().?) };
    } else if (std.mem.eql(u8, next, "between")) {
        const a = iter.next().?;
        _ = iter.next();
        const b = iter.next().?;
        locator = .{ .between = .{ .a = a, .b = b } };
    } else {
        const offset = try parse_coord(next);
        _ = iter.next();
        const from = iter.next().?;
        locator = .{ .offset = .{ .offset = offset, .from = from } };
    }

    return .{ .name = name, .locator = locator.? };
}

fn parse_coord(coord_str: []const u8) !Coord {
    var split = std.mem.splitScalar(u8, coord_str, ',');

    const x = try std.fmt.parseInt(i32, std.mem.trimStart(u8, split.next().?, "+"), 10);
    const y = try std.fmt.parseInt(i32, std.mem.trimStart(u8, split.next().?, "+"), 10);

    return .{ .x = x, .y = y };
}

// Tests

test {
    _ = @import("tests.zig");
}
