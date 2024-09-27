// TODO
// - Add legend
// - Write basic unit tests
// - Add CI
// - Fix Plot wrapper
// - CLI
// - Fix color toString() method
// - Error handling
// - Arena alloator

const std = @import("std");
const print = std.debug.print;
const math = std.math;
const testing = std.testing;
const ArrayList = std.ArrayList;
const AnsiColor = @import("color.zig").AnsiColor;

pub const Config = struct {
    // should height and width be optionals?
    width: usize,
    height: usize,
    lower_bound: ?*f64 = null,
    upper_bound: ?*f64 = null,
    offset: usize = 3,
    caption: ?[]const u8 = null,
    precision: u32,
    caption_color: AnsiColor = AnsiColor.Default,
    axis_color: AnsiColor = AnsiColor.Default,
    label_color: AnsiColor = AnsiColor.Default,
    series_colors: ?[]AnsiColor = null,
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
            const power_of_10 = std.math.pow(u64, 10, @as(u64, @intFromFloat(@ceil((-std.math.log10(interval))))));
            config.setHeight(@intFromFloat(interval * @as(f64, @floatFromInt(power_of_10))));
        } else {
            config.height = @intFromFloat(interval);
        }
    }

    // TODO: optional???
    if (config.offset <= 0) config.offset = 3;

    var ratio: f64 = 1.0;
    if (interval != 0) ratio = @as(f64, @floatFromInt(config.height)) / interval;

    // TODO: remove
    print("{d}", .{ratio});

    // used later in data plotting step
    const scaled_min = min * ratio;
    const scaled_max = max * ratio;
    const intmin: u64 = @intFromFloat(scaled_min);
    const intmax: u64 = @intFromFloat(scaled_max);

    const rows = intmax - intmin;
    const width = len_max + config.offset; // used in join cols step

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
    print("{d}\n", .{max_width});

    for (intmin..intmax + 1) |y| {
        var magnitude: f64 = undefined;
        if (rows > 0) {
            magnitude = max - (@as(f64, @floatFromInt(y - intmin)) * interval / @as(f64, @floatFromInt(rows)));
        } else {
            // QUES: this is probably the case where the graph is just one point
            magnitude = @floatFromInt(y);
        }

        var buf: [10]u8 = undefined;
        const label = try std.fmt.bufPrint(&buf, "{[2]d:[0].[1]}", .{ max_width + 1, precision, magnitude });
        // (w, h) are y axis co-ordinates
        const w = y - intmin;
        var h: usize = 0;
        if (config.offset > label.len) h = config.offset - label.len;
        //const h = @max((config.offset - label.len), 0);

        plot[w][h].text = try allocator.dupe(u8, label);
        //print("(w, h) => ({}, {}), Label: {s}, plot[{d}][{d}].text: {s}\n", .{ w, h, label, w, h, plot[w][h].text });
        plot[w][h].color = config.label_color;
        plot[w][config.offset - 1].text = try allocator.dupe(u8, "┤");
        plot[w][config.offset - 1].color = config.axis_color;
    }

    // TODO: remove
    for (plot) |p|
        for (p) |c| if (!std.mem.eql(u8, c.text, " ")) print("AFTER LOOP {s}\n", .{c.text});

    for (padded_data) |series| {
        const color = AnsiColor.Default;
        //if (i < config.series_colors.len) color = config.series_colors[i];

        var y0: usize = undefined;
        var y1: usize = undefined;

        // this will mark the value on y axis as a point using `┼`
        // what we previously did simply drew the y axis labelling
        // all the points with values using `┤`
        if (!math.isNan(series[0])) {
            // TODO: round()
            y0 = @as(usize, @intFromFloat(series[0] * ratio - scaled_min));
            plot[rows - y0][config.offset - 1].text = try allocator.dupe(u8, "┼"); // first value
            plot[rows - y0][config.offset - 1].color = config.axis_color;
        }

        for (0..(series.len - 1)) |x| {
            const d0 = series[x];
            const d1 = series[x + 1];

            if (math.isNan(d0) and math.isNan(d1)) continue;

            if (!math.isNan(d0) and math.isNan(d1)) {
                // TODO: round()
                y0 = @as(usize, @intFromFloat(d0 * ratio - scaled_min));
                plot[rows - y0][x + config.offset].text = try allocator.dupe(u8, "╴");
                plot[rows - y0][x + config.offset].color = color;
                continue;
            }

            if (math.isNan(d0) and !math.isNan(d1)) {
                // TODO: round()
                y1 = @as(usize, @intFromFloat(d1 * ratio - scaled_min));
                plot[rows - y1][x + config.offset].text = try allocator.dupe(u8, "╶");
                plot[rows - y1][x + config.offset].color = color;
                continue;
            }

            // TODO: round()
            y0 = @as(usize, @intFromFloat(d0 * ratio - scaled_min));
            y1 = @as(usize, @intFromFloat(d1 * ratio - scaled_min));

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

    // TODO: Caption, legend
    if (config.caption) |caption| {
        try lines.append('\n');
        try lines.appendNTimes(' ', config.offset);

        if (caption.len < len_max) try lines.appendNTimes(' ', ((len_max - caption.len) / 2));
        if (config.caption_color != AnsiColor.Default) try lines.appendSlice(config.caption_color.toString());

        try lines.appendSlice(caption);
        if (config.caption_color != AnsiColor.Default) try lines.appendSlice(AnsiColor.Default.toString());
    }
    return lines.toOwnedSlice();
}

// TODO: can this be a closure or something?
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

test "interpolate" {
    const data = [_][]const f64{
        &[_]f64{ 1.0, 2.1, 3.0, 6.9, 1.3, 5.7, 2.3 },
        &[_]f64{ 4.0, 5.5, 2.1, 3.0, 5.1 },
        &[_]f64{ 6.0, 7.0, 8.0, 9.0 },
    };

    const allocator = std.heap.page_allocator;

    var len_max: usize = 0;
    const width: usize = 15;
    for (data) |series| len_max = @max(len_max, series.len);

    // allocate and initialize 2D array by copying input data
    var padded_data = try allocator.alloc([]f64, data.len);
    for (padded_data) |*row| row.* = try allocator.alloc(f64, len_max);
    for (data, 0..) |series, i| {
        std.mem.copyForwards(f64, padded_data[i], series);
    }
    //std.debug.print("INITIAL ARRAY: \n{any}\n", .{padded_data});

    if (width > 0) {
        for (padded_data, 0..) |*series, i| {
            for (series.len..len_max) |j| series.*[j] = math.nan(f64);
            padded_data[i] = try interpolateData(allocator, series.*, width);
        }
    }

    std.debug.print("FINAL ARRAY: \n{any}\n", .{padded_data});
}

test "formatting" {
    const max = 10.0;
    const min = 4.1;
    var log_max: f64 = math.log10(@max(max, min));
    if (min == @as(f64, @floatFromInt(0)) and max == @as(f64, @floatFromInt(0))) {
        log_max = @floatFromInt(-1);
    }
    //std.debug.print("LOG_MAX: {any}\n", .{log_max});

    var precision: u64 = 2;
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

    //std.debug.print("PRECISION: {any}\n", .{precision});

    // const max = 10.0;
    // const min = 4.1;
    var maxbuf: [10]u8 = undefined;
    var minbuf: [10]u8 = undefined;
    const max_str = try std.fmt.bufPrint(&maxbuf, "{[0]d:.[1]}", .{ max, precision });
    const min_str = try std.fmt.bufPrint(&minbuf, "{[0]d:.[1]}", .{ min, precision });
    //print("{s} {d} <=> {s} {d}\n", .{ max_str, max_str.len, min_str, min_str.len });
    const max_num_length = max_str.len;
    const min_num_length = min_str.len;
    const max_width = @max(max_num_length, min_num_length);
    //print("MW {d}\n", .{max_width});
    var buf: [10]u8 = undefined;
    const magnitude: f64 = 32.321;
    const label = try std.fmt.bufPrint(&buf, "{[2]d:[0].[1]}", .{ max_width + 1, precision, magnitude });
    print("LABEL: {s}\n", .{label});
}

test "plot init logic" {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const a = arena.allocator();

    var result = std.ArrayList(u8).init(a);
    defer result.deinit();

    //const cell = struct {
    //    text: []u8,
    //    color: AnsiColor,
    //};
    const rows = 3;
    const w = 4;
    const plot = try a.alloc([]cell, rows + 1);
    for (plot) |*row| {
        const line = try a.alloc(cell, w);
        for (line) |*l| {
            l.*.text = try a.dupe(u8, " ");
            l.*.color = AnsiColor.Default;
        }
        row.* = line;
    }

    const intmin = 1;
    const intmax = 4;
    const max = 10;
    for (intmin..intmax + 1) |y| {
        var magnitude: f64 = undefined;
        if (rows > 0) {
            magnitude = max - (@as(f64, @floatFromInt(y - intmin)) * 3 / @as(f64, @floatFromInt(rows)));
        } else {
            // QUES: this is probably the case where the graph is just one point
            magnitude = @floatFromInt(y);
        }

        var buf: [10]u8 = undefined;
        const label = try std.fmt.bufPrint(&buf, "{[2]d:[0].[1]}", .{ 3 + 1, 2, magnitude });
        print("LABEL: {s}\n", .{label});
        // (w, h) are y axis co-ordinates
        const x = y - intmin;
        const h = @max(2 - @as(i32, @intCast(label.len)), 0);
        // TODO: remove
        print("{d} {d}\n", .{ x, h });

        plot[x][h].text = label;
        plot[x][h].color = AnsiColor.Default;
        plot[x][2 - 1].text = try a.dupe(u8, "┤");
        plot[x][2 - 1].color = AnsiColor.DimGray;
    }

    //const writer = result.writer();
    //for (plot) |row| {
    //    try writer.print("[ ", .{});
    //    for (row) |c| {
    //        try writer.print("{{text: {s}, color: {}}}, ", .{ c.text, c.color });
    //    }
    //    try writer.print("]\n", .{});
    //}

    std.debug.print("{s}\n", .{result.items});

    var data: []const []const f64 = &[_][]const f64{
        &[_]f64{ 1.0, 2.1, 3.0, 6.9, 1.3, 5.7, 2.3 },
    };
    var config = .{
        .width = 15,
        .height = 4,
        .precision = 2,
        .caption = "Test caption",
    };
    const graph = try PlotMany(data[0..], &config);
    std.debug.print("\n\n{s}\n", .{graph});
}

// { 1e0, 2.1e0, 3e0, 6.9e0, 1.3e0, 5.7e0, 2.3e0 }
// { 4e0, 5.5e0, 2.1e0, 3e0, 5.1e0, NaN, NaN }
// { 6e0, 7e0, 8e0, 9e0, NaN, NaN, NaN }

// { 1e0, 2.775e0, 4.1e0, 4.85e0, 2.3e0 }
// { 4e0, 2.95e0, 4.05e0, NaN, NaN }
// { 6e0, 7.75e0, 4.5e0, NaN, NaN }

test "plot" {
    var data: []const []const f64 = &[_][]const f64{
        &[_]f64{ 1, 1, 1, 1, 1 },
    };
    var config = .{
        .width = 15,
        .height = 4,
        .precision = 2,
        .caption = "Test caption",
    };
    const graph = try PlotMany(data[0..], &config);
    std.debug.print("\n\n{s}\n", .{graph});
}
