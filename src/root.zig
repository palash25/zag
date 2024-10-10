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

pub fn Plot(series: []const f64, config: *Config) ![]u8 {
    return PlotMany(&[_][]const f64{series}, config);
}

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

    if (config.lower_bound) |lb| min = @min(min, lb.*);
    if (config.upper_bound) |ub| max = @max(max, ub.*);

    const interval = @abs(max - min);
    // In case height is not provided (default = 0) we calculate it using the interval
    // (1) If the interval between (0 to 1) we calculate height using the formula below
    // (2) In all other cases height = interval
    // In this first case we don't include the case where interval = 0 (i.e. straight line graph)
    // because it causes an error while calculating the log and we can simply work around it by
    // setting height as interval.
    if (config.height <= 0) {
        if (interval <= 1 and interval > 0) {
            const power_of_10 = std.math.pow(u64, 10, @as(u64, @intFromFloat(@ceil((-std.math.log10(interval))))));
            config.setHeight(@intFromFloat(interval * @as(f64, @floatFromInt(power_of_10))));
        } else {
            config.setHeight(@intFromFloat(interval));
        }
    }
    //print("INTERVAL {d} HEIGHT: {d} \n", .{ interval, config.height });

    if (config.offset <= 0) config.offset = 3;

    var ratio: f64 = 1.0;
    if (interval != 0) ratio = @as(f64, @floatFromInt(config.height)) / interval;

    // used later in data plotting step
    const scaled_min = math.round(min * ratio);
    const scaled_max = math.round(max * ratio);
    const intmin: i64 = @intFromFloat(scaled_min);
    const intmax: i64 = @intFromFloat(scaled_max);
    const rows = @as(u64, @abs(intmax - intmin));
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

    var log_max: f64 = math.log10(@max(@abs(max), @abs(min)));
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

    var i = intmin;
    while (i < intmax + 1) : (i += 1) {
        var magnitude: f64 = undefined;
        if (rows > 0) {
            magnitude = max - (@as(f64, @floatFromInt(i - intmin)) * interval / @as(f64, @floatFromInt(rows)));
        } else {
            // QUES: this is probably the case where the graph is just one point
            magnitude = @floatFromInt(i);
        }

        // Question: what would be the appropriate size here?
        // should i use dynamic buffer?
        var buf: [20]u8 = undefined;
        const label = try std.fmt.bufPrint(&buf, "{[2]d:[0].[1]}", .{ max_width + 1, precision, magnitude });
        // (w, h) are y axis co-ordinates
        const w = @as(usize, @intCast(i - intmin));

        // h := int(math.Max(float64(config.Offset)-float64(len(label)), 0))
        var h: usize = 0;
        if (config.offset > label.len) h = config.offset - label.len;
        //const h = @max((config.offset - label.len), 0);

        // Set the y axis in the 2D matrix with label numbers in the column
        // preceeding y axis marks `┤`. For example a graph with y axis (0.0, 2.5, 5.0....)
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
                try lines.appendSlice(try c.toString());
            }
            try lines.appendSlice(value.text);
        }

        if (c != AnsiColor.Default) try lines.appendSlice(try AnsiColor.Default.toString());
    }

    if (config.caption) |caption| {
        try lines.append('\n');
        try lines.appendNTimes(' ', config.offset);

        if (caption.len < len_max) try lines.appendNTimes(' ', ((len_max - caption.len) / 2));
        if (config.caption_color != AnsiColor.Default) try lines.appendSlice(try config.caption_color.toString());

        try lines.appendSlice(caption);
        if (config.caption_color != AnsiColor.Default) try lines.appendSlice(try AnsiColor.Default.toString());
    }
    //print("PLOT\n=======================================\n", .{});
    //for (plot, 0..) |p, j| for (p, 0..) |c, k| {
    //    print("({d}, {d}) => {s}  {s}\n", .{ j, k, c.text, c.color.toString() });
    //};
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
        //print("SF: {d:.3} | SPRING: {d} | BEFORE: {} | AFTER:  {} | AT:  {}\n", .{ spring_factor, spring, before, after, at_point });
        interpolated_data[i] = linearInterpolate(data[@as(usize, @intFromFloat(before))], data[@as(usize, @intFromFloat(after))], at_point);
    }
    interpolated_data[fit_count - 1] = data[data.len - 1];
    return interpolated_data;
}

test "plot" {
    const TestCase = struct {
        input_series: []const f64,
        input_config: Config,
        expected_graph: []const u8,
    };
    // all test cases with multiline string expected output
    // are whitespace sensitive and should not be edited
    const test_cases = [_]TestCase{
        .{
            .input_series = &[_]f64{ 1, 1, 1, 1, 1 },
            .input_config = .{},
            .expected_graph = " 1.00 ┼──── ",
        },
        .{
            .input_series = &[_]f64{ 0, 0, 0, 0, 0 },
            .input_config = .{},
            .expected_graph = " 0.00 ┼──── ",
        },
        .{
            .input_series = &[_]f64{
                2, 1, 1,  2, -2,
                5, 7, 11, 3, 7,
                1,
            },
            .input_config = .{
                // TODO: remove?
                .width = 0,
                .height = 13,
            },
            .expected_graph =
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
        .{ .input_series = &[_]f64{
            2,  1, 1, 2, -2, 5, 7,
            11, 3, 7, 4, 5,  6, 9,
            4,  0, 6, 1, 5,  3, 6,
            2,
        }, .input_config = .{
            .height = 13,
            .caption = "Plot with zag",
        }, .expected_graph = 
        \\ 11.00 ┤      ╭╮              
        \\ 10.00 ┤      ││              
        \\  9.00 ┤      ││    ╭╮        
        \\  8.00 ┤      ││    ││        
        \\  7.00 ┤     ╭╯│╭╮  ││        
        \\  6.00 ┤     │ │││ ╭╯│ ╭╮  ╭╮ 
        \\  5.00 ┤    ╭╯ │││╭╯ │ ││╭╮││ 
        \\  4.00 ┤    │  ││╰╯  ╰╮││││││ 
        \\  3.00 ┤    │  ╰╯     ││││╰╯│ 
        \\  2.00 ┼╮ ╭╮│         ││││  ╰ 
        \\  1.00 ┤╰─╯││         ││╰╯    
        \\  0.00 ┤   ││         ╰╯      
        \\ -1.00 ┤   ││                 
        \\ -2.00 ┤   ╰╯                 
        \\       Plot with zag
        },
        .{
            .input_series = &[_]f64{
                0.2,  0.1, 0.2, 2,   -0.9, 0.7,
                0.91, 0.3, 0.7, 0.4, 0.5,
            },
            .input_config = .{ .height = 2 },
            .expected_graph =
            \\  2.00 ┤  ╭╮ ╭╮    
            \\  0.55 ┼──╯│╭╯╰─── 
            \\ -0.90 ┤   ╰╯      
            ,
        },
        .{
            .input_series = &[_]f64{
                2,  1, 1, 2, -2, 5, 7,
                11, 3, 7, 1,
            },
            .input_config = .{ .height = 4 },
            .expected_graph =
            \\ 11.00 ┤      ╭╮   
            \\  7.75 ┤    ╭─╯│╭╮ 
            \\  4.50 ┼╮ ╭╮│  ╰╯│ 
            \\  1.25 ┤╰─╯││    ╰ 
            \\ -2.00 ┤   ╰╯      
            ,
        },
        .{
            .input_series = &[_]f64{
                0.453, 0.141, 0.951, 0.251,
                0.223, 0.581, 0.771, 0.191,
                0.393, 0.617, 0.478,
            },
            .input_config = .{ .height = 8 },
            .expected_graph =
            \\ 0.95 ┤ ╭╮        
            \\ 0.85 ┤ ││  ╭╮    
            \\ 0.75 ┤ ││  ││    
            \\ 0.65 ┤ ││ ╭╯│ ╭╮ 
            \\ 0.55 ┤ ││ │ │ │╰ 
            \\ 0.44 ┼╮││ │ │╭╯  
            \\ 0.34 ┤│││ │ ││   
            \\ 0.24 ┤││╰─╯ ╰╯   
            \\ 0.14 ┤╰╯         
            ,
        },
        .{
            .input_series = &[_]f64{
                0.01,   0.004,  0.003,  0.0042,
                0.0083, 0.0033, 0.0079,
            },
            .input_config = .{ .height = 7 },
            .expected_graph =
            \\ 0.010 ┼╮      
            \\ 0.009 ┤│      
            \\ 0.008 ┤│  ╭╮╭ 
            \\ 0.007 ┤│  │││ 
            \\ 0.006 ┤│  │││ 
            \\ 0.005 ┤│  │││ 
            \\ 0.004 ┤╰╮╭╯││ 
            \\ 0.003 ┤ ╰╯ ╰╯ 
            ,
        },
        .{
            .input_series = &[_]f64{
                192, 431, 112, 449,  -122, 375,
                782, 123, 911, 1711, 172,
            },
            .input_config = .{ .height = 10 },
            .expected_graph =
            \\ 1711 ┤        ╭╮ 
            \\ 1528 ┤        ││ 
            \\ 1344 ┤        ││ 
            \\ 1161 ┤        ││ 
            \\  978 ┤       ╭╯│ 
            \\  795 ┤     ╭╮│ │ 
            \\  611 ┤     │││ │ 
            \\  428 ┤╭╮╭╮╭╯││ │ 
            \\  245 ┼╯╰╯││ ╰╯ ╰ 
            \\   61 ┤   ││      
            \\ -122 ┤   ╰╯      
            ,
        },
        .{
            .input_series = &[_]f64{
                0.3189989805,  0.149949026,
                0.30142492354, 0.195129182935,
                0.3142492354,  0.1674974513,
                0.3142492354,  0.1474974513,
                0.3047974513,
            },
            .input_config = .{
                .width = 30,
                .height = 5,
                .caption = "Plot with custom height and widht",
            },
            .expected_graph =
            \\ 0.32 ┼╮            ╭─╮     ╭╮     ╭ 
            \\ 0.28 ┤╰╮    ╭─╮   ╭╯ │    ╭╯│    ╭╯ 
            \\ 0.25 ┤ ╰╮  ╭╯ ╰╮ ╭╯  ╰╮  ╭╯ ╰╮   │  
            \\ 0.22 ┤  │ ╭╯   ╰─╯    ╰╮╭╯   ╰╮ ╭╯  
            \\ 0.18 ┤  ╰─╯            ╰╯     ╰─╯   
            \\ 0.15 ┤                              
            \\   Plot with custom height and widht
            ,
        },
        .{
            .input_series = &[_]f64{
                57.76, 54.04, 56.31, 57.02,
                59.5,  52.63, 52.97, 56.44,
                56.75, 52.96, 55.54, 55.09,
                58.22, 56.85, 60.61, 59.62,
                59.73, 59.93, 56.3,  54.69,
                55.32, 54.03, 50.98, 50.48,
                54.55, 47.49, 55.3,  46.74,
                46,    45.8,  49.6,  48.83,
                47.64, 46.61, 54.72, 42.77,
                50.3,  42.79, 41.84, 44.19,
                43.36, 45.62, 45.09, 44.95,
                50.36, 47.21, 47.77, 52.04,
                47.46, 44.19, 47.22, 45.55,
                40.65, 39.64, 37.26, 40.71,
                42.15, 36.45, 39.14, 36.62,
            },
            .input_config = .{
                // TODO: original test case wanted to check for
                // negative width, height and offset
                .width = 0,
                .height = 0,
            },
            .expected_graph =
            \\ 60.61 ┤             ╭╮ ╭╮                                          
            \\ 59.60 ┤   ╭╮        │╰─╯│                                          
            \\ 58.60 ┤   ││      ╭╮│   │                                          
            \\ 57.59 ┼╮ ╭╯│      │││   │                                          
            \\ 56.58 ┤│╭╯ │ ╭─╮  │╰╯   ╰╮                                         
            \\ 55.58 ┤││  │ │ │╭─╯      │╭╮    ╭╮                                 
            \\ 54.57 ┤╰╯  │ │ ││        ╰╯╰╮ ╭╮││      ╭╮                         
            \\ 53.56 ┤    │╭╯ ╰╯           │ ││││      ││                         
            \\ 52.56 ┤    ╰╯               │ ││││      ││           ╭╮            
            \\ 51.55 ┤                     ╰╮││││      ││           ││            
            \\ 50.54 ┤                      ╰╯│││      ││╭╮      ╭╮ ││            
            \\ 49.54 ┤                        │││  ╭─╮ ││││      ││ ││            
            \\ 48.53 ┤                        │││  │ │ ││││      ││ ││            
            \\ 47.52 ┤                        ╰╯│  │ ╰╮││││      │╰─╯╰╮╭╮         
            \\ 46.52 ┤                          ╰─╮│  ╰╯│││      │    │││         
            \\ 45.51 ┤                            ╰╯    │││   ╭──╯    ││╰╮        
            \\ 44.50 ┤                                  │││ ╭╮│       ╰╯ │        
            \\ 43.50 ┤                                  ││╰╮│╰╯          │        
            \\ 42.49 ┤                                  ╰╯ ╰╯            │   ╭╮   
            \\ 41.48 ┤                                                   │   ││   
            \\ 40.48 ┤                                                   ╰╮ ╭╯│   
            \\ 39.47 ┤                                                    ╰╮│ │╭╮ 
            \\ 38.46 ┤                                                     ││ │││ 
            \\ 37.46 ┤                                                     ╰╯ │││ 
            \\ 36.45 ┤                                                        ╰╯╰ 
            ,
        },
        .{
            // With precision
            .input_series = &[_]f64{
                -0.000018527,  -0.021,        -0.00123,
                0.00000021312, -0.0434321234, -0.032413241234,
                0.0000234234,
            },
            .input_config = .{ .width = 45, .height = 5, .precision = 5 },
            .expected_graph =
            \\  0.000023 ┼─╮           ╭────────╮                    ╭ 
            \\ -0.008668 ┤ ╰──╮     ╭──╯        ╰─╮                ╭─╯ 
            \\ -0.017359 ┤    ╰─────╯             ╰╮             ╭─╯   
            \\ -0.026050 ┤                         ╰─╮         ╭─╯     
            \\ -0.034741 ┤                           ╰╮   ╭────╯       
            \\ -0.043432 ┤                            ╰───╯            
            ,
        },
        .{
            // without precision
            .input_series = &[_]f64{
                -0.000018527,  -0.021,        -0.00123,
                0.00000021312, -0.0434321234, -0.032413241234,
                0.0000234234,
            },
            .input_config = .{
                .width = 45,
                .height = 5,
            },
            .expected_graph =
            \\  0.000 ┼─╮           ╭────────╮                    ╭ 
            \\ -0.009 ┤ ╰──╮     ╭──╯        ╰─╮                ╭─╯ 
            \\ -0.017 ┤    ╰─────╯             ╰╮             ╭─╯   
            \\ -0.026 ┤                         ╰─╮         ╭─╯     
            \\ -0.035 ┤                           ╰╮   ╭────╯       
            \\ -0.043 ┤                            ╰───╯            
            ,
        },
        .{
            // TODO: when default height starts working then remove the height
            // from config and in case of a calculated height coming to be 0
            // default it to 1???
            .input_series = &[_]f64{ 0.2, 0.3, 0.2 },
            .input_config = .{
                .height = 1,
                .caption = "override 0 height",
            },
            .expected_graph =
            \\ 0.30 ┤╭╮ 
            \\ 0.20 ┼╯╰ 
            \\   override 0 height
            ,
        },
        // Discontinuous lines
        .{
            .input_series = &[_]f64{ 1, 1, math.nan(f64), 1, 1 },
            .input_config = .{},
            .expected_graph = " 1.00 ┼─╴╶─ ",
        },
        .{
            .input_series = &[_]f64{ math.nan(f64), 1 },
            .input_config = .{},
            .expected_graph = " 1.00 ┤╶ ",
        },
        .{ .input_series = &[_]f64{
            0,             0,             1, 1,
            math.nan(f64), math.nan(f64), 3, 3,
            4,
        }, .input_config = .{}, .expected_graph = 
        \\ 4.00 ┤       ╭ 
        \\ 3.00 ┤     ╶─╯ 
        \\ 2.00 ┤         
        \\ 1.00 ┤ ╭─╴     
        \\ 0.00 ┼─╯       
        },
        .{ .input_series = &[_]f64{
            0.1, 0.2, 0.3,           math.nan(f64), 0.5,
            0.6, 0.7, math.nan(f64), math.nan(f64), 0.9,
            1,
        }, .input_config = .{}, .expected_graph = 
        \\ 1.00 ┤         ╭ 
        \\ 0.90 ┤        ╶╯ 
        \\ 0.80 ┤           
        \\ 0.70 ┤     ╭╴    
        \\ 0.60 ┤    ╭╯     
        \\ 0.50 ┤   ╶╯      
        \\ 0.40 ┤           
        \\ 0.30 ┤ ╭╴        
        \\ 0.20 ┤╭╯         
        \\ 0.10 ┼╯          
        },
        .{ .input_series = &[_]f64{
            0, 0, 0, 0, 1.5, 0, 0, -0.5, 9,  -3, 0, 0, 1, 2, 1, 0, 0, 0, 0,
            0, 0, 0, 0, 1.5, 0, 0, -0.5, 8,  -3, 0, 0, 1, 2, 1, 0, 0, 0, 0,
            0, 0, 0, 0, 1.5, 0, 0, -0.5, 10, -3, 0, 0, 1, 2, 1, 0, 0, 0, 0,
        }, .input_config = .{
            .offset = 10,
            .height = 10,
            .caption = "Graph wtih offset",
        }, .expected_graph = 
        \\     10.00    ┤                                             ╭╮          
        \\      8.70    ┤       ╭╮                                    ││          
        \\      7.40    ┤       ││                 ╭╮                 ││          
        \\      6.10    ┤       ││                 ││                 ││          
        \\      4.80    ┤       ││                 ││                 ││          
        \\      3.50    ┤       ││                 ││                 ││          
        \\      2.20    ┤       ││   ╭╮            ││   ╭╮            ││   ╭╮     
        \\      0.90    ┤   ╭╮  ││  ╭╯╰╮       ╭╮  ││  ╭╯╰╮       ╭╮  ││  ╭╯╰╮    
        \\     -0.40    ┼───╯╰──╯│╭─╯  ╰───────╯╰──╯│╭─╯  ╰───────╯╰──╯│╭─╯  ╰─── 
        \\     -1.70    ┤        ││                 ││                 ││         
        \\     -3.00    ┤        ╰╯                 ╰╯                 ╰╯         
        \\                              Graph wtih offset
        },
        .{ .input_series = &[_]f64{
            -5, -2, -3, -4, 0,  -5, -6, -7,
            -8, 0,  -9, -3, -5, -2, -9, -3,
            -1,
        }, .input_config = .{}, .expected_graph = 
        \\  0.00 ┤   ╭╮   ╭╮       
        \\ -1.00 ┤   ││   ││     ╭ 
        \\ -2.00 ┤╭╮ ││   ││  ╭╮ │ 
        \\ -3.00 ┤│╰╮││   ││╭╮││╭╯ 
        \\ -4.00 ┤│ ╰╯│   │││││││  
        \\ -5.00 ┼╯   ╰╮  │││╰╯││  
        \\ -6.00 ┤     ╰╮ │││  ││  
        \\ -7.00 ┤      ╰╮│││  ││  
        \\ -8.00 ┤       ╰╯││  ││  
        \\ -9.00 ┤         ╰╯  ╰╯  
        },
        .{ .input_series = &[_]f64{
            2, 1, 1, 2, -2, 5, 7, 11, 3, 7, 4,
            5, 6, 9, 4, 0,  6, 1, 5,  3, 6, 2,
        }, .input_config = .{
            .lower_bound = @constCast(&@as(f64, -3)),
            .upper_bound = @constCast(&@as(f64, 13)),
        }, .expected_graph = 
        \\ 13.00 ┤                      
        \\ 12.00 ┤                      
        \\ 11.00 ┤      ╭╮              
        \\ 10.00 ┤      ││              
        \\  9.00 ┤      ││    ╭╮        
        \\  8.00 ┤      ││    ││        
        \\  7.00 ┤     ╭╯│╭╮  ││        
        \\  6.00 ┤     │ │││ ╭╯│ ╭╮  ╭╮ 
        \\  5.00 ┤    ╭╯ │││╭╯ │ ││╭╮││ 
        \\  4.00 ┤    │  ││╰╯  ╰╮││││││ 
        \\  3.00 ┤    │  ╰╯     ││││╰╯│ 
        \\  2.00 ┼╮ ╭╮│         ││││  ╰ 
        \\  1.00 ┤╰─╯││         ││╰╯    
        \\  0.00 ┤   ││         ╰╯      
        \\ -1.00 ┤   ││                 
        \\ -2.00 ┤   ╰╯                 
        \\ -3.00 ┤                      
        },
        // TODO: figure this out, why is the graph not bounded in this case?
        .{ .input_series = &[_]f64{
            2, 1, 1, 2, -2, 5, 7, 11, 3, 7, 4,
            5, 6, 9, 4, 0,  6, 1, 5,  3, 6, 2,
        }, .input_config = .{
            .lower_bound = @constCast(&@as(f64, 0)),
            .upper_bound = @constCast(&@as(f64, 3)),
        }, .expected_graph = 
        \\ 11.00 ┤      ╭╮              
        \\ 10.00 ┤      ││              
        \\  9.00 ┤      ││    ╭╮        
        \\  8.00 ┤      ││    ││        
        \\  7.00 ┤     ╭╯│╭╮  ││        
        \\  6.00 ┤     │ │││ ╭╯│ ╭╮  ╭╮ 
        \\  5.00 ┤    ╭╯ │││╭╯ │ ││╭╮││ 
        \\  4.00 ┤    │  ││╰╯  ╰╮││││││ 
        \\  3.00 ┤    │  ╰╯     ││││╰╯│ 
        \\  2.00 ┼╮ ╭╮│         ││││  ╰ 
        \\  1.00 ┤╰─╯││         ││╰╯    
        \\  0.00 ┤   ││         ╰╯      
        \\ -1.00 ┤   ││                 
        \\ -2.00 ┤   ╰╯                 
        },
    };

    for (test_cases) |tc| {
        var config = tc.input_config;
        const actual_graph = try Plot(tc.input_series, &config);
        //std.debug.print("\n\n{s}\n", .{actual_graph});
        try std.testing.expectEqualStrings(tc.expected_graph, actual_graph);
    }
}

test "plotmany" {
    const TestCase = struct {
        input_series: []const []const f64,
        input_config: Config,
        expected_graph: []const u8,
    };
    // all test cases with multiline string expected output
    // are whitespace sensitive and should not be edited
    const test_cases = [_]TestCase{
        // Test multiple line graphs
        .{
            .input_series = &[_][]const f64{
                &[_]f64{0},
                &[_]f64{1},
                &[_]f64{2},
            },
            .input_config = .{},
            .expected_graph =
            \\ 2.00 ┼ 
            \\ 1.00 ┼ 
            \\ 0.00 ┼ 
            ,
        },
        .{
            .input_series = &[_][]const f64{
                &[_]f64{ 0, 1, 0 },
                &[_]f64{ 2, 3, 4, 3, 2 },
                &[_]f64{ 4, 5, 6, 7, 6, 5, 4 },
            },
            .input_config = .{
                .width = 21,
                .caption = "interpolation test",
            },
            .expected_graph =
            \\ 7.00 ┤        ╭──╮         
            \\ 6.00 ┤    ╭───╯  ╰───╮     
            \\ 5.00 ┤ ╭──╯          ╰──╮  
            \\ 4.00 ┼─╯  ╭───╮         ╰─ 
            \\ 3.00 ┤ ╭──╯   ╰──╮         
            \\ 2.00 ┼─╯         ╰──╮      
            \\ 1.00 ┤ ╭───╮        ╰╮     
            \\ 0.00 ┼─╯   ╰─────────╰──── 
            \\    interpolation test
            ,
        },
        .{
            .input_series = &[_][]const f64{
                &[_]f64{ 0, 0, 2, 2, math.nan(f64) },
                &[_]f64{ 1, 1, 1, 1, 1, 1, 1 },
                &[_]f64{ math.nan(f64), math.nan(f64), math.nan(f64), 0, 0, 2, 2 },
            },
            .input_config = .{},
            .expected_graph =
            \\ 2.00 ┤ ╭─╴╭─ 
            \\ 1.00 ┼────│─ 
            \\ 0.00 ┼─╯╶─╯─ 
            ,
        },
        .{
            .input_series = &[_][]const f64{
                &[_]f64{ 0, 0, 0 },
                &[_]f64{ math.nan(f64), 0, 0 },
                &[_]f64{ math.nan(f64), math.nan(f64), 0 },
            },
            .input_config = .{},
            .expected_graph =
            \\ 0.00 ┼╶╶ 
            ,
        },
    };

    for (test_cases) |tc| {
        var config = tc.input_config;
        const actual_graph = try PlotMany(tc.input_series, &config);
        //std.debug.print("\n\n{s}\n", .{actual_graph});
        try std.testing.expectEqualStrings(tc.expected_graph, actual_graph);
    }
}
