const std = @import("std");
const io = std.io;
const process = std.process;
const zag = @import("root.zig");

pub fn main() !void {
    //const stderr = std.io.getStdErr().writer();
    //const args = try std.process.argsAlloc(allocator);
    //defer std.process.argsFree(allocator, args);
    //var arg_iter = try std.process.ArgIterator.initWithAllocator(allocator);
    //defer arg_iter.deinit();
    // Print usage
    //try stderr.print("Usage of {s}:\n", .{args[0]});
    //try stderr.print("  {s} [options]\n", .{args[0]});
    //try stderr.print("Options:\n", .{});
    //var argParser = std.ArgParser.init(allocator);
    //try argParser.addOption('h', "height", "height in text rows, 0 for auto-scaling", .{ .required = false });
    //try argParser.addOption('w', "width", "width in columns, 0 for auto-scaling", .{ .required = false });
    //try argParser.addOption('o', "offset", "offset in columns, for the label", .{ .required = false });
    //try argParser.addOption('p', "precision", "precision of data point labels along the y-axis", .{ .required = false });
    //try argParser.addOption('c', "caption", "caption for the graph", .{ .required = false });
    //try argParser.addFlag('r', "realtime", "enables realtime graph for data stream");
    //try argParser.addOption('b', "buffer", "data points buffer when realtime graph enabled", .{ .required = false });
    //try argParser.addOption('f', "fps", "set fps to control graph render frequency", .{ .required = false });
    //try argParser.addOption("sc", "series-colors", "comma-separated series colors", .{ .required = false });
    //try argParser.addOption("cc", "caption-color", "caption color of the plot", .{ .required = false });
    //try argParser.addOption("ac", "axis-color", "y-axis color of the plot", .{ .required = false });
    //try argParser.addOption("lc", "label-color", "y-axis label color", .{ .required = false });
    //try argParser.addOption("sl", "series-legends", "comma-separated series legends", .{ .required = false });
    //try argParser.addOption("lb", "lower-bound", "lower bound for vertical axis", .{ .required = false });
    //try argParser.addOption("ub", "upper-bound", "upper bound for vertical axis", .{ .required = false });
    //try argParser.addOption('d', "delimiter", "data delimiter for input stream", .{ .required = false });
    //try argParser.addOption("sn", "series-num", "number of series in input data", .{ .required = false });
    //try stderr.print("{s} expects data points from stdin. Invalid values are logged to stderr.\n", .{args[0]});
    // Parse the arguments
    //try argParser.parse();
    // Access parsed values
    //if (argParser.findOption("height")) |height_str| {
    //    const height = try std.fmt.parseInt(usize, height_str, 10);
    //    // Use height value
    //}
    // Similar parsing for other options...

    const stdin = std.io.getStdIn().reader();
    var buffer: [1024]u8 = undefined;

    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    var temp_input = std.ArrayList(std.ArrayList(f64)).init(allocator);

    // dynamic array of []f64
    // inside loop adds inputs to dynamic []f64
    // converts them to []f64 in the temp_input
    // converts temp input to owned

    // should be an owned list of dynamic []f64 instead and then use a counter to append
    var outer_arraylist_initialized = false;
    var count: usize = 0;
    while (try stdin.readUntilDelimiterOrEof(&buffer, '\n')) |line| {
        count = std.mem.count(u8, line, ",");
        std.debug.print("INITIALIZED {d} {s}\n", .{ count, line });
        var points = std.mem.splitSequence(u8, line, ",");
        if (!outer_arraylist_initialized) {
            for (0..count + 1) |_| {
                try temp_input.append(std.ArrayList(f64).init(allocator));
                std.debug.print("Created ArrayList at index \n", .{});
            }
            outer_arraylist_initialized = true;
        }
        std.debug.print("{any}", .{temp_input.items[0]});
        //var temp_points = std.ArrayList(f64).init(allocator);
        std.debug.print("\nLINE: {s} PEEK: {s}\n", .{ line, points.peek().? });

        var i: usize = 0;
        while (points.next()) |point| : (i += 1) {
            if (std.mem.eql(u8, point, "") or std.mem.eql(u8, point, " ")) {
                //try temp_points.append(std.math.nan(f64));
                try temp_input.items[i].append(std.math.nan(f64));
                continue;
            }
            const v = try std.fmt.parseFloat(f64, std.mem.trim(u8, point, " \t\n\r"));
            std.debug.print("VALUE: {d}\n", .{v});
            try temp_input.items[i].append(v);
        }

        //try temp_input.append(try temp_points.toOwnedSlice());
    }
    const input = try allocator.alloc([]f64, count + 1);
    for (temp_input.items, 0..) |*item, i| {
        input[i] = try item.toOwnedSlice();
    }
    std.debug.print("INPUT: {any}\n", .{input});

    var cfg = zag.Config{};
    const graph = try zag.PlotMany(input, &cfg);
    std.debug.print("{s}\n", .{graph});
}
