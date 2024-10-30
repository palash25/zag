const std = @import("std");
const io = std.io;
const process = std.process;
const zag = @import("root.zig");
const clap = @import("clap");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();
    // TODO: uncomment
    //defer _ = gpa.deinit();

    const params = comptime clap.parseParamsComptime(
        \\-h, --help            Display this help and exit.
        \\-h, --height <usize>  height in text rows, 0 for auto-scaling
        \\-w, --width <usize>   width in columns, 0 for auto-scaling
        \\-o, --offset <usize>  offset in columns, for the label
        \\-p, --precision <u8>  precision of data point labels along the y-axis
        \\-c, --caption <str>   caption for the graph
        \\-r, --realtime       enables realtime graph for data stream
        \\-b, --buffer <usize>  data points buffer when realtime graph enabled
        \\-f, --fps <u8>       set fps to control graph render frequency
        \\    --sc <str>       comma-separated series colors
        \\    --cc <str>       caption color of the plot
        \\    --ac <str>       y-axis color of the plot
        \\    --lc <str>       y-axis label color
        \\    --sl <str>       comma-separated series legends
        \\    --lb <f64>       lower bound for vertical axis
        \\    --ub <f64>       upper bound for vertical axis
        \\-d, --delimiter <str> data delimiter for input stream
        \\    --sn <usize>     number of series in input data
        \\
    );
    var diag = clap.Diagnostic{};
    var res = clap.parse(clap.Help, &params, clap.parsers.default, .{
        .diagnostic = &diag,
        .allocator = gpa.allocator(),
    }) catch |err| {
        // Report useful error and exit
        diag.report(std.io.getStdErr().writer(), err) catch {};
        return err;
    };
    defer res.deinit();

    if (res.args.help != 0)
        std.debug.print("--help\n", .{});
    if (res.args.sn) |n|
        std.debug.print("--number = {}\n", .{n});
    //for (res.args.string) |s|
    //    std.debug.print("--string = {s}\n", .{s});
    //for (res.positionals[0]) |pos|
    //    std.debug.print("{s}\n", .{pos});

    //try stderr.print("{s} expects data points from stdin. Invalid values are logged to stderr.\n", .{args[0]});

    const stdin = std.io.getStdIn().reader();
    var buffer: [1024]u8 = undefined;

    var temp_input = std.ArrayList(std.ArrayList(f64)).init(allocator);
    defer temp_input.deinit();

    var outer_arraylist_initialized = false;
    const series_num = res.args.sn.?;
    while (try stdin.readUntilDelimiterOrEof(&buffer, '\n')) |line| {
        if (std.mem.count(u8, line, ",") + 1 != series_num) @panic("Input elements don't match with series_num");
        var points = std.mem.splitSequence(u8, line, ",");
        if (!outer_arraylist_initialized) {
            for (0..series_num) |_| {
                try temp_input.append(std.ArrayList(f64).init(allocator));
            }
            outer_arraylist_initialized = true;
        }
        //std.debug.print("{any}", .{temp_input.items[0]});
        //std.debug.print("\nLINE: {s} PEEK: {s}\n", .{ line, points.peek().? });

        var i: usize = 0;
        while (points.next()) |point| : (i += 1) {
            if (std.mem.eql(u8, point, "") or std.mem.eql(u8, point, " ")) {
                //try temp_points.append(std.math.nan(f64));
                try temp_input.items[i].append(std.math.nan(f64));
                continue;
            }
            const v = try std.fmt.parseFloat(f64, std.mem.trim(u8, point, " \t\n\r"));
            //std.debug.print("VALUE: {d}\n", .{v});
            try temp_input.items[i].append(v);
        }
    }
    const input = try allocator.alloc([]f64, series_num);
    defer allocator.free(input);
    for (temp_input.items, 0..) |*item, i| {
        input[i] = try item.toOwnedSlice();
    }
    std.debug.print("INPUT: {any}\n", .{input});

    var cfg = zag.Config{};
    const graph = try zag.PlotMany(input, &cfg);
    std.debug.print("{s}\n", .{graph});
}
