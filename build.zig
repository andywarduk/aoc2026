//! Advent of Code 2026 build script.
//!
//! Every `dayNN/main.zig` directory is picked up automatically, giving:
//!   zig build dayNN          build and run day NN
//!   zig build test-dayNN     run day NN's tests
//!   zig build test           run all tests (shared lib + every day)
//!   zig build                install every day to zig-out/bin
//! Add -Doptimize=ReleaseFast for an optimised build.

const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const io = b.graph.io;

    // Re-run configuration when day directories are added or removed
    b.dependOnDirectoryContents(b.path("."));

    // Shared helper library
    const aoc = b.addModule("aoc", .{
        .root_source_file = b.path("aoc/aoc.zig"),
        .target = target,
        .optimize = optimize,
    });

    const test_all = b.step("test", "Run all tests");
    const run_aoc_tests = b.addRunArtifact(b.addTest(.{ .root_module = aoc }));
    run_aoc_tests.has_side_effects = true; // Always re-run, never report a cached result
    test_all.dependOn(&run_aoc_tests.step);

    var day: u8 = 1;
    while (day <= 25) : (day += 1) {
        const name = b.fmt("day{d:0>2}", .{day});
        const src = b.fmt("{s}/main.zig", .{name});

        const rel = std.fs.path.join(b.allocator, &.{ b.root.sub_path, src }) catch @panic("OOM");
        b.root.root_dir.handle.access(io, rel, .{}) catch continue;

        const mod = b.createModule(.{
            .root_source_file = b.path(src),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "aoc", .module = aoc }},
        });

        // Executable
        const exe = b.addExecutable(.{ .name = name, .root_module = mod });
        const install = b.addInstallArtifact(exe, .{});
        b.getInstallStep().dependOn(&install.step);

        const run = b.addRunArtifact(exe);
        run.setCwd(b.path("."));
        run.step.dependOn(&install.step);
        run.addPassthruArgs();
        b.step(name, b.fmt("Run {s}", .{name})).dependOn(&run.step);

        // Tests
        const run_tests = b.addRunArtifact(b.addTest(.{ .root_module = mod }));
        run_tests.has_side_effects = true; // Always re-run, never report a cached result
        b.step(b.fmt("test-{s}", .{name}), b.fmt("Test {s}", .{name})).dependOn(&run_tests.step);
        test_all.dependOn(&run_tests.step);
    }
}
