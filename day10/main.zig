const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 10;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    // Build maps from the input
    const maps = try parseInput(gpa, text);
    defer freeMaps(gpa, maps);

    // Run parts
    try aoc.printAnswers(init, try part1(gpa, maps), try part2(gpa, maps));
}

pub fn part1(allocator: Allocator, maps: []const Map) !u64 {
    var answer: u64 = 1;

    for (maps) |map| {
        // Sum all shortest distances to the shelter
        answer *= try sumDistances(allocator, map, map.robots);
    }

    return answer;
}

pub fn part2(allocator: Allocator, maps: []const Map) !u64 {
    var answer: u64 = 1;

    for (maps) |map| {
        answer *= try shortestAllPathsToShelter(allocator, map);
    }

    return answer;
}

fn sumDistances(allocator: Allocator, map: Map, robots: []const Coord) !u64 {
    var robot_sum: u64 = 0;

    for (robots) |robot| {
        robot_sum += try shortestPathToShelter(allocator, map, robot);
    }

    return robot_sum;
}

const WorkEnt1 = struct {
    coord: Coord,
    dist: u64,
};

fn shortestPathToShelter(allocator: Allocator, map: Map, robot: Coord) !u64 {
    // Create the work queue
    var work: std.Deque(WorkEnt1) = .empty;
    defer work.deinit(allocator);

    // Create the visited hash set
    var visited: std.AutoHashMapUnmanaged(Coord, void) = .empty;
    defer visited.deinit(allocator);

    // Push the first work entry and mark as visited
    try work.pushBack(allocator, WorkEnt1{ .coord = robot, .dist = 0 });
    try visited.put(allocator, robot, {});

    // Get the next work entry
    while (work.popFront()) |work_item| {
        // Unpack coordinates
        const x = work_item.coord.x;
        const y = work_item.coord.y;

        // On the shelter?
        if (map.lines[y][x] == .Shelter) {
            // Yes - return distance travelled
            return work_item.dist;
        }

        // Add one to distance travelled
        const dist = work_item.dist + 1;

        // Check all adjacent squares for valid movements
        try checkSquare(allocator, x, y - 1, dist, map, &visited, &work);
        try checkSquare(allocator, x + 1, y, dist, map, &visited, &work);
        try checkSquare(allocator, x, y + 1, dist, map, &visited, &work);
        try checkSquare(allocator, x - 1, y, dist, map, &visited, &work);
    }

    @panic("Route not found");
}

fn checkSquare(allocator: Allocator, x: u64, y: u64, dist: u64, map: Map, visited: *std.AutoHashMapUnmanaged(Coord, void), work: *std.Deque(WorkEnt1)) !void {
    // Valid movement is landing on an empty square or the shelter
    if (map.lines[y][x] == .Empty or map.lines[y][x] == .Shelter) {
        const coord = Coord{ .x = x, .y = y };

        // Already visited this coordinate?
        if (!visited.contains(coord)) {
            // No - add work item and mark as visited
            try work.pushBack(allocator, WorkEnt1{ .coord = coord, .dist = dist });
            try visited.put(allocator, coord, {});
        }
    }
}

const WorkEnt2 = struct {
    coords: []const Coord,
    depth: u64,
    estimate: u64, // depth + heuristic
};

const movements: [4][2]i8 = .{ .{ 0, -1 }, .{ 1, 0 }, .{ 0, 1 }, .{ -1, 0 } };

fn shortestAllPathsToShelter(allocator: Allocator, map: Map) !u64 {
    // Calculate distance from shelter for all grid positions
    const dists = try shelterDistances(allocator, map);
    defer freeGrid(allocator, dists);

    // Create work priority queue
    var work: std.PriorityQueue(WorkEnt2, void, pqCmp) = .empty;
    defer work.deinit(allocator);

    // Create best route hash map
    var best: std.HashMapUnmanaged([]const Coord, u64, CoordsContext, std.hash_map.default_max_load_percentage) = .empty;
    defer {
        var it = best.keyIterator();
        while (it.next()) |k| allocator.free(k.*);
        best.deinit(allocator);
    }

    // Duplicate robot positions coordinate array
    const start = try allocator.dupe(Coord, map.robots);

    // Add to the best hash map
    best.put(allocator, start, 0) catch |err| {
        allocator.free(start);
        return err;
    };

    // Push first work item
    try work.push(allocator, .{ .coords = start, .depth = 0, .estimate = maxDistance(dists, start) });

    // Create scratch array for new robot positions
    const new_pos = try allocator.alloc(Coord, map.robots.len);
    defer allocator.free(new_pos);

    // Get next work item
    while (work.pop()) |work_item| {
        // Skip stale entries superseded by a shorter route
        if (work_item.depth > best.get(work_item.coords).?) continue;

        // All robots in a shelter?
        if (maxDistance(dists, work_item.coords) == 0) {
            // Yes - return walk depth
            return work_item.depth;
        }

        // Calculate new depth
        const depth = work_item.depth + 1;

        // Loop all available movements
        for (movements) |movement| {
            // Robots that can move do, the rest stay put
            var moved = false;

            for (work_item.coords, new_pos) |robot, *new| {
                if (checkMovement(map, robot, movement[0], movement[1])) {
                    new.* = moveCoord(robot, movement);
                    moved = true;
                } else {
                    new.* = robot;
                }
            }

            // If no robots can move in this direction then skip it
            if (!moved) continue;

            // Check against the best depth so far for the robot positions
            const gop = try best.getOrPut(allocator, new_pos);

            if (gop.found_existing) {
                // Better than we've found already?
                if (depth >= gop.value_ptr.*) {
                    // No - skip
                    continue;
                }
            } else {
                // Replace the scratch key with an owned copy
                gop.key_ptr.* = allocator.dupe(Coord, new_pos) catch |err| {
                    best.removeByPtr(gop.key_ptr);
                    return err;
                };
            }

            // Set the depth
            gop.value_ptr.* = depth;

            // Add work item for the new robot positions
            try work.push(allocator, .{
                .coords = gop.key_ptr.*,
                .depth = depth,
                .estimate = depth + maxDistance(dists, new_pos),
            });
        }
    }

    @panic("Route not found");
}

const unreachable_dist = std.math.maxInt(u32);

fn shelterDistances(allocator: Allocator, map: Map) ![][]u32 {
    const grid = try allocator.alloc([]u32, map.lines.len);
    var rows_done: usize = 0;
    errdefer {
        for (grid[0..rows_done]) |row| allocator.free(row);
        allocator.free(grid);
    }

    // Set distance from shelter to max for all squares
    for (map.lines, grid) |line, *row| {
        row.* = try allocator.alloc(u32, line.len);
        @memset(row.*, unreachable_dist);
        rows_done += 1;
    }

    // Create work queue
    var queue: std.Deque(Coord) = .empty;
    defer queue.deinit(allocator);

    // Look for shelters on the map
    for (map.lines, 0..) |line, y| {
        for (line, 0..) |square, x| {
            if (square == .Shelter) {
                // Set grid distance to zero and add work item for the shelter
                grid[y][x] = 0;
                try queue.pushBack(allocator, .{ .x = x, .y = y });
            }
        }
    }

    // Get next work item
    while (queue.popFront()) |coord| {
        // Calculate new distance
        const dist = grid[coord.y][coord.x] + 1;

        // Check all movement directions
        for (movements) |movement| {
            // Calculate next coordinate
            const next = moveCoord(coord, movement);

            // If it's a wall or we got here a quicker way, skip to next
            if (map.lines[next.y][next.x] == .Wall or grid[next.y][next.x] <= dist) {
                continue;
            }

            // Set distance in the grid and push work item
            grid[next.y][next.x] = dist;
            try queue.pushBack(allocator, next);
        }
    }

    return grid;
}

fn freeGrid(allocator: Allocator, grid: [][]u32) void {
    for (grid) |row| allocator.free(row);
    allocator.free(grid);
}

fn maxDistance(dists: []const []u32, robots: []const Coord) u64 {
    var max: u64 = 0;

    // Calculate the maximum distance a robot is from its shelter
    for (robots) |robot| max = @max(max, dists[robot.y][robot.x]);

    return max;
}

fn moveCoord(coord: Coord, movement: [2]i8) Coord {
    // Apply a movement to a coordinate
    return .{
        .x = @intCast(@as(isize, @intCast(coord.x)) + movement[0]),
        .y = @intCast(@as(isize, @intCast(coord.y)) + movement[1]),
    };
}

fn checkMovement(map: Map, coord: Coord, dx: i8, dy: i8) bool {
    const x: usize = @intCast(@as(isize, @intCast(coord.x)) + dx);
    const y: usize = @intCast(@as(isize, @intCast(coord.y)) + dy);

    // Movement is valid if landing on an empty square or the shelter
    return switch (map.lines[y][x]) {
        .Empty, .Shelter => true,
        else => false,
    };
}

const CoordsContext = struct {
    pub fn hash(_: CoordsContext, key: []const Coord) u64 {
        // Hash the whole slice as bytes
        return std.hash.Wyhash.hash(0, std.mem.sliceAsBytes(key));
    }

    pub fn eql(_: CoordsContext, a: []const Coord, b: []const Coord) bool {
        // Compare the whole slice as bytes
        return std.mem.eql(u8, std.mem.sliceAsBytes(a), std.mem.sliceAsBytes(b));
    }
};

fn pqCmp(_: void, a: WorkEnt2, b: WorkEnt2) std.math.Order {
    // Priority queue comparison function - estimate first then depth
    return switch (std.math.order(a.estimate, b.estimate)) {
        .eq => std.math.order(b.depth, a.depth),
        else => |order| order,
    };
}

// Input parsing

const Square = enum { Wall, Empty, Shelter };

const Coord = struct {
    x: usize,
    y: usize,
};

const Map = struct { lines: [][]Square, robots: []Coord };

pub fn parseInput(allocator: Allocator, text: []const u8) ![]Map {
    var result: std.ArrayListUnmanaged(Map) = .empty;
    defer result.deinit(allocator);

    var maps = std.mem.splitSequence(u8, text, "\n\n");

    while (maps.next()) |map_text| {
        var lines: std.ArrayListUnmanaged([]Square) = .empty;
        errdefer lines.deinit(allocator);

        var robots: std.ArrayListUnmanaged(Coord) = .empty;
        errdefer robots.deinit(allocator);

        var y: usize = 0;
        var line_iter = std.mem.splitScalar(u8, map_text, '\n');
        while (line_iter.next()) |line| {
            var line_arr = try allocator.alloc(Square, line.len);
            errdefer allocator.free(line_arr);

            for (line, 0..) |c, x| {
                switch (c) {
                    '#' => line_arr[x] = .Wall,
                    '.' => line_arr[x] = .Empty,
                    '@' => {
                        try robots.append(allocator, Coord{ .x = x, .y = y });
                        line_arr[x] = .Empty;
                    },
                    'S' => line_arr[x] = .Shelter,
                    else => return error.InvalidChar,
                }
            }

            try lines.append(allocator, line_arr);
            y += 1;
        }

        // Reserve first so nothing can fail once the lines are moved into the map
        try result.ensureUnusedCapacity(allocator, 1);

        const owned_lines = try lines.toOwnedSlice(allocator);
        const owned_robots = try robots.toOwnedSlice(allocator);

        result.appendAssumeCapacity(.{ .lines = owned_lines, .robots = owned_robots });
    }

    return result.toOwnedSlice(allocator);
}

fn freeOneMap(allocator: Allocator, map: Map) void {
    for (map.lines) |line| allocator.free(line);
    allocator.free(map.lines);
    allocator.free(map.robots);
}

pub fn freeMaps(allocator: Allocator, maps: []Map) void {
    for (maps) |map| freeOneMap(allocator, map);
    allocator.free(maps);
}

// Tests

test {
    _ = @import("tests.zig");
}
