const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 6;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLinesWithAllocator(gpa, text, inputTransform);
    defer aoc.input.freeInput(gpa, input);

    var adj = try resolveAdjacency(gpa, input);
    defer freeAdjacency(gpa, &adj);

    // Run parts
    const p1 = try part1(gpa, adj);

    const p2anchors = [_]Coord{ Coord{ .x = 47, .y = 30 }, Coord{ .x = 29, .y = 59 }, Coord{ .x = 56, .y = 35 } };
    const p2 = try part2(gpa, adj, p2anchors, 2026);
    defer gpa.free(p2);

    try aoc.printAnswers(init, p1, p2);
}

pub const Adjacency = std.AutoHashMapUnmanaged(u16, std.AutoHashMapUnmanaged(u16, void));

pub fn resolveAdjacency(allocator: Allocator, input: []const InputEnt) !Adjacency {
    var adj: Adjacency = .empty;
    errdefer freeAdjacency(allocator, &adj);

    for (input) |ent| {
        var it = ent.dst.keyIterator();
        while (it.next()) |dst| {
            try link(allocator, &adj, ent.src, dst.*);
            try link(allocator, &adj, dst.*, ent.src);
        }
    }
    return adj;
}

fn link(allocator: Allocator, adj: *Adjacency, a: u16, b: u16) !void {
    const gop = try adj.getOrPutValue(allocator, a, .empty);
    try gop.value_ptr.put(allocator, b, {});
}

pub fn freeAdjacency(allocator: Allocator, adj: *Adjacency) void {
    var it = adj.valueIterator();
    while (it.next()) |v| v.deinit(allocator);
    adj.deinit(allocator);
}

const Part1WorkItem = struct {
    id: u16,
    depth: u16,
};

pub fn part1(allocator: Allocator, adj: Adjacency) !u64 {
    var work_queue: std.Deque(Part1WorkItem) = .empty;
    defer work_queue.deinit(allocator);

    var visited: std.AutoHashMapUnmanaged(u16, u16) = .empty;
    defer visited.deinit(allocator);

    // Find the corners and add to the work queue
    var adj_iter = adj.iterator();
    while (adj_iter.next()) |ent| {
        if (ent.value_ptr.*.size == 2) {
            try work_queue.pushBack(allocator, Part1WorkItem{ .id = ent.key_ptr.*, .depth = 0 });
            try visited.put(allocator, ent.key_ptr.*, 0);
        }
    }

    // Get next work queue item
    while (work_queue.popFront()) |work_item| {
        // Get the adjacency entry for the work item
        const adj_ent = adj.get(work_item.id).?;

        // Walk through all links
        var conn_iter = adj_ent.keyIterator();
        while (conn_iter.next()) |dst| {
            // Already visited?
            if (visited.getPtr(dst.*)) |visit_ent| {
                // Yes - is this path shorter?
                if (visit_ent.* > work_item.depth) {
                    // Yes - update
                    visit_ent.* = work_item.depth;
                }
            } else {
                // No - add to work queue
                try work_queue.pushBack(allocator, Part1WorkItem{ .id = dst.*, .depth = work_item.depth + 1 });
                try visited.put(allocator, dst.*, work_item.depth + 1);
            }
        }
    }

    var answer: u64 = 0;
    var max_dist: u16 = 0;

    var visit_iter = visited.iterator();
    while (visit_iter.next()) |visit| {
        if (visit.value_ptr.* > max_dist) {
            answer = visit.key_ptr.*;
            max_dist = visit.value_ptr.*;
        }
    }

    return answer;
}

const Part2WorkItem = struct {
    id: u16,
    north: bool,
};

pub const Coord = struct {
    x: i16,
    y: i16,
};

pub const Coords = std.AutoHashMapUnmanaged(u16, Coord);

pub fn part2(allocator: Allocator, adj: Adjacency, anchors: [3]Coord, target: u16) ![]u8 {
    var work_queue: std.Deque(Part2WorkItem) = .empty;
    defer work_queue.deinit(allocator);

    var coords: Coords = .empty;
    defer coords.deinit(allocator);

    // Find a corner
    var adj_iter = adj.iterator();
    while (adj_iter.next()) |ent| {
        if (ent.value_ptr.*.size == 2) {
            // Place corner at 0,0
            try coords.put(allocator, ent.key_ptr.*, Coord{ .x = 0, .y = 0 });

            var corner_adj_iter = ent.value_ptr.*.keyIterator();
            if (corner_adj_iter.next()) |north| {
                // Place north point at 0,1
                try coords.put(allocator, north.*, Coord{ .x = 0, .y = 1 });
                try work_queue.pushBack(allocator, Part2WorkItem{ .id = north.*, .north = true });
            }

            if (corner_adj_iter.next()) |east| {
                // Place east point at 1,0
                try coords.put(allocator, east.*, Coord{ .x = 1, .y = 0 });
                try work_queue.pushBack(allocator, Part2WorkItem{ .id = east.*, .north = false });
            }

            break;
        }
    }

    // Get next work queue item
    while (work_queue.popFront()) |work_item| {
        const pos = coords.get(work_item.id).?;

        // Get the adjacency entry for the work item
        const adj_ent = adj.get(work_item.id).?;

        // Walk through all links
        var conn_iter = adj_ent.keyIterator();
        while (conn_iter.next()) |dst| {
            // Has this link already been placed?
            if (!coords.contains(dst.*)) {
                // No - need to place it
                if (anchored(dst.*, work_item.north, adj, coords)) {
                    // Must be east
                    try coords.put(allocator, dst.*, Coord{ .x = pos.x + 1, .y = pos.y });
                    try work_queue.pushBack(allocator, Part2WorkItem{ .id = dst.*, .north = false });
                } else {
                    // Must be north
                    try coords.put(allocator, dst.*, Coord{ .x = pos.x, .y = pos.y + 1 });
                    try work_queue.pushFront(allocator, Part2WorkItem{ .id = dst.*, .north = true });
                }
            }
        }
    }

    // Work out point transformation
    const points: [3]Coord = .{ coords.get(1).?, coords.get(2).?, coords.get(3).? };
    const isometry = try isometry_2d(points, anchors);

    // Calculate target coordinates
    const answer_pt = isometry.apply(coords.get(target).?);

    return std.fmt.allocPrint(allocator, "{},{}", .{ answer_pt.x, answer_pt.y });
}

fn anchored(id: u16, north: bool, adj: Adjacency, coords: Coords) bool {
    // Get the adjacency entry for the work item
    const adj_ent = adj.get(id).?;

    if (!north and adj_ent.size < 4) {
        // Is an east edge
        return true;
    }

    var placed: usize = 0;

    // Walk through all links
    var conn_iter = adj_ent.keyIterator();
    while (conn_iter.next()) |dst| {
        // Has this link already been placed?
        if (coords.contains(dst.*)) {
            // Yes
            placed += 1;
        }
    }

    return (placed == 2);
}

// The 8 possible R matrices (dihedral group D₄)
const all_R: [8][2][2]i16 = .{
    .{ .{ 1, 0 }, .{ 0, 1 } }, // 0°
    .{ .{ 0, -1 }, .{ 1, 0 } }, // 90° CCW
    .{ .{ -1, 0 }, .{ 0, -1 } }, // 180°
    .{ .{ 0, 1 }, .{ -1, 0 } }, // 270° CCW
    .{ .{ 1, 0 }, .{ 0, -1 } }, // flip x
    .{ .{ -1, 0 }, .{ 0, 1 } }, // flip y
    .{ .{ 0, 1 }, .{ 1, 0 } }, // flip x + 90°
    .{ .{ 0, -1 }, .{ -1, 0 } }, // flip x + 270°
};

pub const Isometry = struct {
    R: [2][2]i16,
    t: Coord,

    pub fn apply(self: Isometry, p: Coord) Coord {
        return Coord{ .x = self.R[0][0] * p.x + self.R[0][1] * p.y + self.t.x, .y = self.R[1][0] * p.x + self.R[1][1] * p.y + self.t.y };
    }
};

pub fn isometry_2d(p: [3]Coord, q: [3]Coord) !Isometry {
    for (all_R) |R| {
        // Compute translation from first point
        const tx = q[0].x - (R[0][0] * p[0].x + R[0][1] * p[0].y);
        const ty = q[0].y - (R[1][0] * p[0].x + R[1][1] * p[0].y);

        // Verify against other 2 points
        var ok = true;

        for (1..3) |i| {
            const px = R[0][0] * p[i].x + R[0][1] * p[i].y + tx;
            const py = R[1][0] * p[i].x + R[1][1] * p[i].y + ty;

            if (px != q[i].x or py != q[i].y) {
                ok = false;
                break;
            }
        }

        if (ok) {
            return .{ .R = R, .t = Coord{ .x = tx, .y = ty } };
        }
    }

    return error.NoMatch;
}

// Input parsing

const InputEnt = struct {
    src: u16,
    dst: std.AutoHashMapUnmanaged(u16, void),

    pub fn deinit(self: *InputEnt, allocator: Allocator) void {
        self.dst.deinit(allocator);
    }
};

pub fn inputTransform(allocator: Allocator, line: []const u8) !InputEnt {
    var parts = std.mem.splitScalar(u8, line, '-');

    const src_str = parts.next() orelse return error.InvalidInput;
    const src = try std.fmt.parseInt(u16, src_str, 10);

    const dsts_str = parts.next() orelse return error.InvalidInput;
    var dst_str_iter = std.mem.splitScalar(u8, dsts_str, ',');

    var dst_map: std.AutoHashMapUnmanaged(u16, void) = .empty;
    errdefer dst_map.deinit(allocator);

    while (dst_str_iter.next()) |dst_str| {
        const dst = try std.fmt.parseInt(u16, dst_str, 10);
        try dst_map.put(allocator, dst, {});
    }

    return InputEnt{ .src = src, .dst = dst_map };
}

// Tests

test {
    _ = @import("tests.zig");
}
