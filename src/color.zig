const std = @import("std");
const testing = std.testing;

pub const AnsiColor = enum(u8) {
    Default = 0,
    // AliceBlue = 255,
    // AntiqueWhite = 255,
    Aqua = 14,
    Aquamarine = 122,
    //Azure = 15,
    // Beige = 230,
    Bisque = 224,
    Black = 188, // dummy value
    // BlanchedAlmond = 230,
    Blue = 12,
    BlueViolet = 92,
    Brown = 88,
    BurlyWood = 180,
    CadetBlue = 73,
    Chartreuse = 118,
    Chocolate = 166,
    Coral = 209,
    CornflowerBlue = 68,
    // Cornsilk = 230,
    Crimson = 161,
    // Cyan = 14,
    DarkBlue = 18,
    DarkCyan = 30,
    DarkGoldenrod = 136,
    DarkGray = 248,
    DarkGreen = 22,
    DarkKhaki = 143,
    DarkMagenta = 90,
    DarkOliveGreen = 59,
    DarkOrange = 208,
    DarkOrchid = 134,
    // DarkRed = 88,
    DarkSalmon = 173,
    DarkSeaGreen = 108,
    DarkSlateBlue = 60,
    DarkSlateGray = 238,
    DarkTurquoise = 44,
    // DarkViolet = 92,
    DeepPink = 198,
    DeepSkyBlue = 39,
    DimGray = 242,
    DodgerBlue = 33,
    Firebrick = 124,
    // FloralWhite = 15,
    ForestGreen = 28,
    Fuchsia = 13,
    Gainsboro = 253,
    // GhostWhite = 15,
    Gold = 220,
    Goldenrod = 178,
    Gray = 8,
    Green = 2,
    GreenYellow = 155,
    // Honeydew = 15,
    HotPink = 205,
    IndianRed = 167,
    Indigo = 54,
    // Ivory = 15,
    Khaki = 222,
    Lavender = 254,
    // LavenderBlush = 255,
    // LawnGreen = 118,
    // LemonChiffon = 230,
    LightBlue = 152,
    LightCoral = 210,
    LightCyan = 195,
    // LightGoldenrodYellow = 230,
    LightGray = 252,
    LightGreen = 120,
    LightPink = 217,
    LightSalmon = 216,
    LightSeaGreen = 37,
    LightSkyBlue = 117,
    LightSlateGray = 103,
    // LightSteelBlue = 152,
    // LightYellow = 230,
    Lime = 10,
    LimeGreen = 77,
    // Linen = 255,
    // Magenta = 13,
    Maroon = 1,
    MediumAquamarine = 79,
    MediumBlue = 20,
    // MediumOrchid = 134,
    MediumPurple = 98,
    MediumSeaGreen = 72,
    MediumSlateBlue = 99,
    MediumSpringGreen = 48,
    MediumTurquoise = 80,
    MediumVioletRed = 162,
    MidnightBlue = 17,
    // MintCream = 15,
    // MistyRose = 224,
    // Moccasin = 223,
    // NavajoWhite = 223,
    Navy = 4,
    // OldLace = 230,
    Olive = 3,
    OliveDrab = 64,
    Orange = 214,
    OrangeRed = 202,
    Orchid = 170,
    // PaleGoldenrod = 223,
    // PaleGreen = 120,
    PaleTurquoise = 159,
    PaleVioletRed = 168,
    // PapayaWhip = 230,
    // PeachPuff = 223,
    // Peru = 173,
    Pink = 218,
    Plum = 182,
    // PowderBlue = 152,
    Purple = 5,
    Red = 9,
    RosyBrown = 138,
    RoyalBlue = 63,
    SaddleBrown = 94,
    // Salmon = 210,
    SandyBrown = 215,
    SeaGreen = 29,
    // SeaShell = 15,
    Sienna = 131,
    Silver = 7,
    // SkyBlue = 117,
    SlateBlue = 62,
    SlateGray = 66,
    //Snow = 15,
    // SpringGreen = 48,
    SteelBlue = 67,
    // Tan = 180,
    Teal = 6,
    // Thistle = 182,
    Tomato = 203,
    // Turquoise = 80,
    Violet = 213,
    // Wheat = 223,
    White = 15,
    // WhiteSmoke = 255,
    Yellow = 11,
    YellowGreen = 149,

    pub fn toString(self: AnsiColor) ![]const u8 {
        if (self == AnsiColor.Default) {
            return "\x1b[0m";
        }
        const color_u8 = @as(u8, @intFromEnum(self));

        if (color_u8 <= @as(u8, @intFromEnum(AnsiColor.Silver))) {
            // 3-bit color
            var buf: [16]u8 = undefined;
            return std.fmt.bufPrintZ(&buf, "\x1b[{d}m", .{30 + color_u8}) catch unreachable;
        }

        if (color_u8 <= @as(u8, @intFromEnum(AnsiColor.White))) {
            // 4-bit color
            var buf: [16]u8 = undefined;
            return std.fmt.bufPrintZ(&buf, "\x1b[{d}m", .{82 + color_u8}) catch unreachable;
        }
        //std.debug.print("{s}", .{"\x1B[38;5;159m /usr/local/bin/zig\x1B[0m\n"});
        var buf: [16]u8 = undefined;
        // 8-bit color
        return std.fmt.bufPrint(&buf, "\x1b[38;5;{d}m", .{color_u8}) catch unreachable;
    }
};

test "color" {
    const TestCase = struct {
        input_color: AnsiColor,
        expected_string: []const u8,
    };

    const test_cases = [_]TestCase{
        .{
            .input_color = AnsiColor.YellowGreen,
            .expected_string = "\x1b[38;5;149m",
        },
        .{
            .input_color = AnsiColor.Default,
            .expected_string = "\x1b[0m",
        },
        .{
            .input_color = AnsiColor.Red,
            .expected_string = "\x1b[91m",
        },
        // TODO make 3 bit colors work
        //.{
        //    .input_color = AnsiColor.Silver,
        //    .expected_string = "\x1b[91m",
        //},
    };

    for (test_cases) |tc| {
        const actual_string = try tc.input_color.toString();
        try testing.expectEqualSlices(u8, tc.expected_string, actual_string);
        std.debug.print("\n{s} TEST COLOR\n", .{actual_string});
    }
}
