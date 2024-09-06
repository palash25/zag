//! By convention, root.zig is the root source file when making a library. If
//! you are making an executable, the convention is to delete this file and
//! start with main.zig instead.
//!
//! https://github.com/orhanbalci/rasciigraph/blob/master/src/lib.rs
//! https://github.com/kroitor/asciichart/blob/master/asciichartpy/__init__.py
//! https://github.com/guptarohit/asciigraph/blob/master/utils.go
//! https://claude.ai/chat/0b1734a8-960c-4bda-a446-5c6afd2beffe
const std = @import("std");
const math = std.math;
const testing = std.testing;
const AnsiColor = @import("ansi_color.zig").AnsiColor;

export fn add(a: i32, b: i32) i32 {
    return a + b;
}

test "basic add functionality" {
    try testing.expect(add(3, 7) == 10);
}

pub const Config = struct {
    width: i32,
    height: i32,
    lower_bound: ?*f64,
    upper_bound: ?*f64,
    offset: i32,
    caption: []const u8,
    precision: u32,
    caption_color: AnsiColor,
    axis_color: AnsiColor,
    label_color: AnsiColor,
    series_colors: []AnsiColor,
    series_legends: [][]const u8,
};

pub fn Plot(series: []f64, config: Config) []u8 {
    return PlotMany([].{series}, .{});
}

pub fn PlotMany(data: [][]f64, config: Config) []u8 {
    // config and deep copy

    var len_max = 0;
    for (data) |series| len_max = @max(len_max, series.len);

    // const nan_f64: f64 = std.math.nan(f64);
    //if (config.width > 0) {
    //    for (data) |series| {
    //        for j = data.len; j < len_max; j += 1 {
    //			// pad with NaN
    //		}
    //		data = interpolateData(data, config.width)
    //    }
    //	len_max = config.width;
    //}

    // Find the min and max out of all the slices
    var min = math.inf(f64);
    var max = -math.inf(f64);
    for (data) |series| {
        min = @max(min, std.mem.min(f64, series) orelse continue);
        max = @max(max, std.mem.max(f64, series) orelse continue);
    }

    // LB, UB is only there in Go impl
    if (config.lower_bound) |lb| {
        min = @min(min, lb.*);
    }

    if (config.upper_bound) |ub| {
        max = @max(max, ub.*);
    }

    const interval = @fabs(max - min);
    if (config.Height <= 0) {
        if (@intFromFloat(interval) <= 0) {
            config.Height = @intFromFloat(interval * std.math.pow(f64, 10, @intFromFloat(std.math.ceil(-std.math.log10(interval)))));
        } else {
            config.Height = @intFromFloat(interval);
        }
    }

    if (config.offset <= 0) config.offset = 3;

    var ratio = 1.0;
    if (interval != 0) ratio = float64(config.height) / interval;

    // might not be used
    const scaled_min = min * ratio;
    const scaled_max = max * ratio;

    const intmin = @intFromFloat(scaled_min);
    const intmax = @intFromFloat(scaled_max);

    // is this different from config.width?????????
    const rows = intmax - intmin;
    const width = len_max + config.offset;

    const cell = struct {
        text: []u8,
        color: AnsiColor,
    };
}

// This is used to upsample/downsample data according to the width.
fn interpolateData(data: []f64, fit_count: i32) []f64 {
    _ = data;
    _ = fit_count;
    @compileError("NOT IMPLEMENTED");

    //var interpolatedData []float64

    //springFactor := float64(len(data)-1) / float64(fitCount-1)
    //interpolatedData = append(interpolatedData, data[0])

    //for i := 1; i < fitCount-1; i++ {
    //	spring := float64(i) * springFactor
    //	before := math.Floor(spring)
    //	after := math.Ceil(spring)
    //	atPoint := spring - before
    //	interpolatedData = append(interpolatedData, linearInterpolate(data[int(before)], data[int(after)], atPoint))
    //}
    //interpolatedData = append(interpolatedData, data[len(data)-1])
    //return interpolatedData
}
