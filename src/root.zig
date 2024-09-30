// TODO
// - Add legend
// - Write basic unit tests
// - Add CI
// - Fix Plot wrapper
// - CLI
// - Fix color toString() method
// - Error handling
// - Arena alloator
// - Fix configuration related segfaults

const std = @import("std");
const print = std.debug.print;
const math = std.math;
const testing = std.testing;
const ArrayList = std.ArrayList;
const AnsiColor = @import("color.zig").AnsiColor;

pub const Config = struct {
    width: usize = 0,
    height: usize = 0,
    // LowerBound sets the graph's minimum value for the vertical axis. It will be ignored
    // if the series contains a lower value.
    lower_bound: ?*f64 = null,
    // UpperBound sets the graph's maximum value for the vertical axis. It will be ignored
    // if the series contains a bigger value.
    upper_bound: ?*f64 = null,
    offset: usize = 3,
    caption: ?[]const u8 = null,
    precision: u32 = 2,
    caption_color: AnsiColor = AnsiColor.Default,
    // AxisColor sets the axis color.
    axis_color: AnsiColor = AnsiColor.Default,
    // LabelColor sets the axis label color.
    label_color: AnsiColor = AnsiColor.Default,
    // SeriesColors sets the series colors.
    series_colors: ?[]AnsiColor = null,
    // SeriesLegends sets the legend text for the corresponding series.
    series_legends: ?[][]const u8 = null,

    fn setHeight(self: *Config, height: usize) void {
        self.height = height;
    }
};

//pub fn Plot(series: []const f64, config: Config) ![]u8 {
//    return PlotMany(&[1][]const f64{series}, config);
//}

pub const cell = struct {
    text: []u8,
    color: AnsiColor,
};

pub fn PlotMany(data: []const []const f64, config: *Config) ![]u8 {
    var len_max: usize = 0;
    for (data) |series| len_max = @max(len_max, series.len);

    // allocate and initialize 2D array by copying input data
    const allocator = std.heap.page_allocator;
    var padded_data = try allocator.alloc([]f64, data.len);
    for (padded_data) |*row| row.* = try allocator.alloc(f64, len_max);
    for (data, 0..) |series, i| {
        std.mem.copyForwards(f64, padded_data[i], series);
    }

    // process the 2D array by padding and interpolating data
    if (config.width > 0) {
        for (padded_data, 0..) |*series, i| {
            for (series.len..len_max) |j| series.*[j] = math.nan(f64);
            padded_data[i] = try interpolateData(allocator, series.*, config.width);
        }
        len_max = config.width;
    }

    // Find the min and max out of all the slices
    var min = math.inf(f64);
    var max = -math.inf(f64);
    for (data) |series| {
        min = @min(min, std.mem.min(f64, series));
        max = @max(max, std.mem.max(f64, series));
    }

    // LB, UB is only there in Go impl
    if (config.lower_bound) |lb| min = @min(min, lb.*);
    if (config.upper_bound) |ub| max = @max(max, ub.*);

    // TODO: unit test
    const interval = @abs(max - min);
    if (config.height <= 0) {
        // can this cast be removed?
        if (@as(u64, @intFromFloat(interval)) <= 0) {
            print("INTERVAL {d:.2} cfg.height: {d}  max {d}  min {d}\n", .{ interval, config.height, max, min });
            const power_of_10 = std.math.pow(u64, 10, @as(u64, @intFromFloat(@ceil((-std.math.log10(interval))))));
            config.setHeight(@intFromFloat(interval * @as(f64, @floatFromInt(power_of_10))));
        } else {
            print("INTERVAL {d:.2}", .{interval});
            config.setHeight(@intFromFloat(interval));
        }
    }

    if (config.offset <= 0) config.offset = 3;

    var ratio: f64 = 1.0;
    if (interval != 0) ratio = @as(f64, @floatFromInt(config.height)) / interval;

    //rows := int(math.Abs(float64(intmax2 - intmin2)))

    // used later in data plotting step
    const scaled_min = math.round(min * ratio);
    const scaled_max = math.round(max * ratio);
    print("\nsmin {d} smax {d}\n", .{ scaled_min, scaled_max });
    const intmin: i64 = @intFromFloat(scaled_min);
    const intmax: i64 = @intFromFloat(scaled_max);
    const rows = @as(u64, @abs(intmax - intmin));
    const width = len_max + config.offset; // used in join cols step
    print("ratio {d} intmin {d} intmax {d} rows {d} width {d}\n", .{ ratio, intmin, intmax, rows, width });

    const plot = try allocator.alloc([]cell, rows + 1);
    for (plot) |*row| {
        const line = try allocator.alloc(cell, width);
        for (line) |*l| {
            l.*.text = try allocator.dupe(u8, " ");
            l.*.color = AnsiColor.Default;
        }
        row.* = line;
    }

    // why this? figure out
    // TESTED
    var log_max: f64 = math.log10(@max(max, min));
    if (min == @as(f64, @floatFromInt(0)) and max == @as(f64, @floatFromInt(0))) {
        log_max = @floatFromInt(-1);
    }

    var precision = config.precision;
    if (log_max < 0) {
        // negative log
        if (try std.math.mod(f64, log_max, 1) != 0) {
            // non-zero digits after decimal
            precision += @intFromFloat(@abs(log_max));
        } else {
            precision += @intFromFloat(@abs(log_max) - 1.0);
        }
    } else if (log_max > 2) {
        precision = 0;
    }

    var maxbuf: [20]u8 = undefined;
    var minbuf: [20]u8 = undefined;
    const max_num_length = (try std.fmt.bufPrint(&maxbuf, "{[0]d:.[1]}", .{ max, precision })).len;
    const min_num_length = (try std.fmt.bufPrint(&minbuf, "{[0]d:.[1]}", .{ min, precision })).len;
    const max_width = @max(max_num_length, min_num_length);
    print("MXW {d}\n", .{max_width});

    var i = intmin;
    while (i < intmax + 1) : (i += 1) {
        var magnitude: f64 = undefined;
        if (rows > 0) {
            magnitude = max - (@as(f64, @floatFromInt(i - intmin)) * interval / @as(f64, @floatFromInt(rows)));
        } else {
            // QUES: this is probably the case where the graph is just one point
            magnitude = @floatFromInt(i);
        }

        var buf: [10]u8 = undefined;
        const label = try std.fmt.bufPrint(&buf, "{[2]d:[0].[1]}", .{ max_width + 1, precision, magnitude });
        // (w, h) are y axis co-ordinates
        const w = @as(usize, @intCast(i - intmin));

        // h := int(math.Max(float64(config.Offset)-float64(len(label)), 0))
        var h: usize = 0;
        if (config.offset > label.len) h = config.offset - label.len;
        //const h = @max((config.offset - label.len), 0);

        print("(w, h) => ({d} {d})\n", .{ w, h });

        // Set the y axis in the 2D matrix with label numbers in the column
        // preceeding y axis marks `┤`. For example,
        // ┌─────┬───┬──┬──┐
        // │"5.0"│"┤"│  │  │
        // └─────┴───┴──┴──┘
        // ┌─────┬───┬──┬──┐
        // │"2.5"│"┤"│  │  │
        // └─────┴───┴──┴──┘
        // ┌─────┬───┬──┬──┐
        // │"0.0"│"┤"│  │  │
        // └─────┴───┴──┴──┘
        // Note: the actual in-memory representation would contain cell type
        // with both fields but this diagram shows only strings for simplicity
        plot[w][h].text = try allocator.dupe(u8, label);
        plot[w][h].color = config.label_color;
        plot[w][config.offset - 1].text = try allocator.dupe(u8, "┤");
        plot[w][config.offset - 1].color = config.axis_color;
    }

    for (padded_data) |series| {
        const color = AnsiColor.Default;
        //if (i < config.series_colors.len) color = config.series_colors[i];

        var y0: usize = undefined;
        var y1: usize = undefined;

        // this will mark the value on y axis as a point using `┼`
        // what we previously did simply drew the y axis labelling
        // all the points with values using `┤`
        if (!math.isNan(series[0])) {
            y0 = @as(usize, @intFromFloat(math.round(series[0] * ratio) - scaled_min));
            plot[rows - y0][config.offset - 1].text = try allocator.dupe(u8, "┼"); // first value
            plot[rows - y0][config.offset - 1].color = config.axis_color;
        }

        for (0..(series.len - 1)) |x| {
            const d0 = series[x];
            const d1 = series[x + 1];

            if (math.isNan(d0) and math.isNan(d1)) continue;

            if (!math.isNan(d0) and math.isNan(d1)) {
                y0 = @as(usize, @intFromFloat(math.round(d0 * ratio) - scaled_min));
                plot[rows - y0][x + config.offset].text = try allocator.dupe(u8, "╴");
                plot[rows - y0][x + config.offset].color = color;
                continue;
            }

            if (math.isNan(d0) and !math.isNan(d1)) {
                y1 = @as(usize, @intFromFloat(math.round(d1 * ratio) - scaled_min));
                plot[rows - y1][x + config.offset].text = try allocator.dupe(u8, "╶");
                plot[rows - y1][x + config.offset].color = color;
                continue;
            }

            y0 = @as(usize, @intFromFloat(math.round(d0 * ratio) - scaled_min));
            y1 = @as(usize, @intFromFloat(math.round(d1 * ratio) - scaled_min));
            if (y0 == y1) {
                plot[rows - y0][config.offset + x].text = try allocator.dupe(u8, "─");
            } else {
                if (y0 > y1) {
                    // line goes down then plateus, you will see this char forming valleys
                    plot[rows - y1][x + config.offset].text = try allocator.dupe(u8, "╰");
                    // line plateus then goes down, you will see this char forming peaks
                    plot[rows - y0][x + config.offset].text = try allocator.dupe(u8, "╮");
                } else {
                    // goes up then plateus, forms steps or other part of the peak
                    plot[rows - y1][x + config.offset].text = try allocator.dupe(u8, "╭");
                    // plateus then goes up, forms steps or other part of the valley
                    plot[rows - y0][x + config.offset].text = try allocator.dupe(u8, "╯");
                }

                const start = @min(y0, y1) + 1;
                const end = @max(y0, y1);
                for (start..end) |y| plot[rows - y][x + config.offset].text = try allocator.dupe(u8, "│");
            }
            const start = @min(y0, y1);
            const end = @max(y0, y1);
            for (start..end) |y| plot[rows - y][x + config.offset].color = color;
        }
    }

    var lines = ArrayList(u8).init(allocator);
    defer lines.deinit();
    for (plot, 0..) |horizontal, h| {
        if (h != 0) {
            try lines.append('\n');
        }

        var last_char_idx: usize = 0;
        var index = width;
        while (index > 0) {
            index -= 1;
            if (std.mem.eql(u8, horizontal[index].text, " ")) {
                last_char_idx = index;
                break;
            }
        }

        var c = AnsiColor.Default;
        for (0..(last_char_idx + 1)) |idx| {
            const value = horizontal[idx];
            if (value.color != c) {
                c = value.color;
                try lines.appendSlice(c.toString());
            }
            try lines.appendSlice(value.text);
        }

        if (c != AnsiColor.Default) try lines.appendSlice(AnsiColor.Default.toString());
    }

    if (config.caption) |caption| {
        try lines.append('\n');
        try lines.appendNTimes(' ', config.offset);

        if (caption.len < len_max) try lines.appendNTimes(' ', ((len_max - caption.len) / 2));
        if (config.caption_color != AnsiColor.Default) try lines.appendSlice(config.caption_color.toString());

        try lines.appendSlice(caption);
        if (config.caption_color != AnsiColor.Default) try lines.appendSlice(AnsiColor.Default.toString());
    }
    print("PLOT\n=======================================\n", .{});
    for (plot, 0..) |p, j| for (p, 0..) |c, k| {
        print("({d}, {d}) => {s}  {s}\n", .{ j, k, c.text, c.color.toString() });
    };
    return lines.toOwnedSlice();
}

fn linearInterpolate(before: f64, after: f64, atPoint: f64) f64 {
    return before + (after - before) * atPoint;
}

// This is used to upsample/downsample data according to the width.
fn interpolateData(allocator: std.mem.Allocator, data: []f64, fit_count: usize) ![]f64 {
    //const anon_func = struct {
    //    fn call(a: f64, b: f64, c: f64) f64 {
    //        return a + (b - a) * c;
    //    }
    //}.call;

    const interpolated_data = try allocator.alloc(f64, fit_count);
    interpolated_data[0] = data[0];

    // stretch/compress factor or scaling factor
    const spring_factor = @as(f64, @floatFromInt(data.len - 1)) / @as(f64, @floatFromInt(fit_count - 1));
    for (1..(fit_count - 1)) |i| {
        const spring = @as(f64, @floatFromInt(i)) * spring_factor;
        const before = math.floor(spring);
        const after = math.ceil(spring);
        const at_point = spring - before;
        // interpolated_data[i] = anon_func(data[@as(usize, @intFromFloat(before))], data[@as(usize, @intFromFloat(after))], at_point);
        //print("SF: {d:.3} | SPRING: {d} | BEFORE: {} | AFTER:  {} | AT:  {}\n", .{ spring_factor, spring, before, after, at_point });
        interpolated_data[i] = linearInterpolate(data[@as(usize, @intFromFloat(before))], data[@as(usize, @intFromFloat(after))], at_point);
    }
    interpolated_data[fit_count - 1] = data[data.len - 1];
    return interpolated_data;
}

//test "display" {
//    var config = .{
//        .width = 0,
//        .height = 13,
//        .precision = 2,
//        .caption = "Test caption",
//    };
//    var data2: []const []const f64 = &[_][]const f64{
//        &[_]f64{ 2, 1, 1, 2, -2, 5, 7, 11, 3, 7, 1 },
//    };
//    //const config2 = .{};
//    const graph2 = try PlotMany(data2[0..], &config);
//    std.debug.print("\n\n{s}\n", .{graph2});
//}

// Drawing characters and their hex
// ─  \xe2\x94\x80
// ┼  \xe2\x94\xbc
// ╰  \xe2\x95\xb0
// ╮  \xe2\x95\xae
// space \x20
// \x0A for newline (LF)
// \x0D for carriage return (CR)
// \x09 for tab

test "plot" {
    const TestCase = struct {
        input_series: []const []const f64,
        input_config: Config,
        expected_graph: []const u8,
    };

    const test_cases = [_]TestCase{
        .{
            .input_series = &[_][]const f64{&[_]f64{ 1, 1, 1, 1, 1 }},
            .input_config = .{ .width = 15, .height = 4, .precision = 2 },
            .expected_graph = " 1.00 ┼──────────────\x20",
        },
        .{
            .input_series = &[_][]const f64{&[_]f64{ 0, 0, 0, 0, 0 }},
            .input_config = .{ .width = 5, .height = 4, .precision = 2 },
            .expected_graph = " 0.00 ┼────\x20",
        },
        .{ .input_series = &[_][]const f64{&[_]f64{ 2, 1, 1, 2, -2, 5, 7, 11, 3, 7, 1 }}, .input_config = .{ .width = 0, .height = 13, .precision = 2 }, .expected_graph = 
        \\ 11.00 ┤      ╭╮   
        \\ 10.00 ┤      ││   
        \\  9.00 ┤      ││   
        \\  8.00 ┤      ││   
        \\  7.00 ┤     ╭╯│╭╮ 
        \\  6.00 ┤     │ │││ 
        \\  5.00 ┤    ╭╯ │││ 
        \\  4.00 ┤    │  │││ 
        \\  3.00 ┤    │  ╰╯│ 
        \\  2.00 ┼╮ ╭╮│    │ 
        \\  1.00 ┤╰─╯││    ╰ 
        \\  0.00 ┤   ││      
        \\ -1.00 ┤   ││      
        \\ -2.00 ┤   ╰╯      
        },
        // Add more test cases
    };

    for (test_cases) |tc| {
        var config = tc.input_config;
        const actual_graph = try PlotMany(tc.input_series, &config);

        const alloc = testing.allocator;
        const expected_normalized = try std.mem.replaceOwned(u8, alloc, tc.expected_graph, "\r\n", "\n");
        const graph_normalized = try std.mem.replaceOwned(u8, alloc, actual_graph, "\r\n", "\n");
        defer alloc.free(expected_normalized);
        defer alloc.free(graph_normalized);
        std.debug.print("\n\n{s}\n", .{graph_normalized});
        try std.testing.expectEqualStrings(expected_normalized, graph_normalized);
    }
}
