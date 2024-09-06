const std = @import("std");

const AnsiColor = u8;

const Default: AnsiColor = 0;
const AliceBlue: AnsiColor = 255;
const AntiqueWhite: AnsiColor = 255;
const Aqua: AnsiColor = 14;
const Aquamarine: AnsiColor = 122;
const Azure: AnsiColor = 15;
const Beige: AnsiColor = 230;
const Bisque: AnsiColor = 224;
const Black: AnsiColor = 188; // dummy value
const BlanchedAlmond: AnsiColor = 230;
const Blue: AnsiColor = 12;
const BlueViolet: AnsiColor = 92;
const Brown: AnsiColor = 88;
const BurlyWood: AnsiColor = 180;
const CadetBlue: AnsiColor = 73;
const Chartreuse: AnsiColor = 118;
const Chocolate: AnsiColor = 166;
const Coral: AnsiColor = 209;
const CornflowerBlue: AnsiColor = 68;
const Cornsilk: AnsiColor = 230;
const Crimson: AnsiColor = 161;
const Cyan: AnsiColor = 14;
const DarkBlue: AnsiColor = 18;
const DarkCyan: AnsiColor = 30;
const DarkGoldenrod: AnsiColor = 136;
const DarkGray: AnsiColor = 248;
const DarkGreen: AnsiColor = 22;
const DarkKhaki: AnsiColor = 143;
const DarkMagenta: AnsiColor = 90;
const DarkOliveGreen: AnsiColor = 59;
const DarkOrange: AnsiColor = 208;
const DarkOrchid: AnsiColor = 134;
const DarkRed: AnsiColor = 88;
const DarkSalmon: AnsiColor = 173;
const DarkSeaGreen: AnsiColor = 108;
const DarkSlateBlue: AnsiColor = 60;
const DarkSlateGray: AnsiColor = 238;
const DarkTurquoise: AnsiColor = 44;
const DarkViolet: AnsiColor = 92;
const DeepPink: AnsiColor = 198;
const DeepSkyBlue: AnsiColor = 39;
const DimGray: AnsiColor = 242;
const DodgerBlue: AnsiColor = 33;
const Firebrick: AnsiColor = 124;
const FloralWhite: AnsiColor = 15;
const ForestGreen: AnsiColor = 28;
const Fuchsia: AnsiColor = 13;
const Gainsboro: AnsiColor = 253;
const GhostWhite: AnsiColor = 15;
const Gold: AnsiColor = 220;
const Goldenrod: AnsiColor = 178;
const Gray: AnsiColor = 8;
const Green: AnsiColor = 2;
const GreenYellow: AnsiColor = 155;
const Honeydew: AnsiColor = 15;
const HotPink: AnsiColor = 205;
const IndianRed: AnsiColor = 167;
const Indigo: AnsiColor = 54;
const Ivory: AnsiColor = 15;
const Khaki: AnsiColor = 222;
const Lavender: AnsiColor = 254;
const LavenderBlush: AnsiColor = 255;
const LawnGreen: AnsiColor = 118;
const LemonChiffon: AnsiColor = 230;
const LightBlue: AnsiColor = 152;
const LightCoral: AnsiColor = 210;
const LightCyan: AnsiColor = 195;
const LightGoldenrodYellow: AnsiColor = 230;
const LightGray: AnsiColor = 252;
const LightGreen: AnsiColor = 120;
const LightPink: AnsiColor = 217;
const LightSalmon: AnsiColor = 216;
const LightSeaGreen: AnsiColor = 37;
const LightSkyBlue: AnsiColor = 117;
const LightSlateGray: AnsiColor = 103;
const LightSteelBlue: AnsiColor = 152;
const LightYellow: AnsiColor = 230;
const Lime: AnsiColor = 10;
const LimeGreen: AnsiColor = 77;
const Linen: AnsiColor = 255;
const Magenta: AnsiColor = 13;
const Maroon: AnsiColor = 1;
const MediumAquamarine: AnsiColor = 79;
const MediumBlue: AnsiColor = 20;
const MediumOrchid: AnsiColor = 134;
const MediumPurple: AnsiColor = 98;
const MediumSeaGreen: AnsiColor = 72;
const MediumSlateBlue: AnsiColor = 99;
const MediumSpringGreen: AnsiColor = 48;
const MediumTurquoise: AnsiColor = 80;
const MediumVioletRed: AnsiColor = 162;
const MidnightBlue: AnsiColor = 17;
const MintCream: AnsiColor = 15;
const MistyRose: AnsiColor = 224;
const Moccasin: AnsiColor = 223;
const NavajoWhite: AnsiColor = 223;
const Navy: AnsiColor = 4;
const OldLace: AnsiColor = 230;
const Olive: AnsiColor = 3;
const OliveDrab: AnsiColor = 64;
const Orange: AnsiColor = 214;
const OrangeRed: AnsiColor = 202;
const Orchid: AnsiColor = 170;
const PaleGoldenrod: AnsiColor = 223;
const PaleGreen: AnsiColor = 120;
const PaleTurquoise: AnsiColor = 159;
const PaleVioletRed: AnsiColor = 168;
const PapayaWhip: AnsiColor = 230;
const PeachPuff: AnsiColor = 223;
const Peru: AnsiColor = 173;
const Pink: AnsiColor = 218;
const Plum: AnsiColor = 182;
const PowderBlue: AnsiColor = 152;
const Purple: AnsiColor = 5;
const Red: AnsiColor = 9;
const RosyBrown: AnsiColor = 138;
const RoyalBlue: AnsiColor = 63;
const SaddleBrown: AnsiColor = 94;
const Salmon: AnsiColor = 210;
const SandyBrown: AnsiColor = 215;
const SeaGreen: AnsiColor = 29;
const SeaShell: AnsiColor = 15;
const Sienna: AnsiColor = 131;
const Silver: AnsiColor = 7;
const SkyBlue: AnsiColor = 117;
const SlateBlue: AnsiColor = 62;
const SlateGray: AnsiColor = 66;
const Snow: AnsiColor = 15;
const SpringGreen: AnsiColor = 48;
const SteelBlue: AnsiColor = 67;
const Tan: AnsiColor = 180;
const Teal: AnsiColor = 6;
const Thistle: AnsiColor = 182;
const Tomato: AnsiColor = 203;
const Turquoise: AnsiColor = 80;
const Violet: AnsiColor = 213;
const Wheat: AnsiColor = 223;
const White: AnsiColor = 15;
const WhiteSmoke: AnsiColor = 255;
const Yellow: AnsiColor = 11;
const YellowGreen: AnsiColor = 149;

const ColorNames = std.StringHashMap(AnsiColor).init(.{
    .{ "default", Default },
    .{ "aliceblue", AliceBlue },
    .{ "antiquewhite", AntiqueWhite },
    .{ "aqua", Aqua },
    .{ "aquamarine", Aquamarine },
    .{ "azure", Azure },
    .{ "beige", Beige },
    .{ "bisque", Bisque },
    .{ "black", Black },
    .{ "blanchedalmond", BlanchedAlmond },
    .{ "blue", Blue },
    .{ "blueviolet", BlueViolet },
    .{ "brown", Brown },
    .{ "burlywood", BurlyWood },
    .{ "cadetblue", CadetBlue },
    .{ "chartreuse", Chartreuse },
    .{ "chocolate", Chocolate },
    .{ "coral", Coral },
    .{ "cornflowerblue", CornflowerBlue },
    .{ "cornsilk", Cornsilk },
    .{ "crimson", Crimson },
    .{ "cyan", Cyan },
    .{ "darkblue", DarkBlue },
    .{ "darkcyan", DarkCyan },
    .{ "darkgoldenrod", DarkGoldenrod },
    .{ "darkgray", DarkGray },
    .{ "darkgreen", DarkGreen },
    .{ "darkkhaki", DarkKhaki },
    .{ "darkmagenta", DarkMagenta },
    .{ "darkolivegreen", DarkOliveGreen },
    .{ "darkorange", DarkOrange },
    .{ "darkorchid", DarkOrchid },
    .{ "darkred", DarkRed },
    .{ "darksalmon", DarkSalmon },
    .{ "darkseagreen", DarkSeaGreen },
    .{ "darkslateblue", DarkSlateBlue },
    .{ "darkslategray", DarkSlateGray },
    .{ "darkturquoise", DarkTurquoise },
    .{ "darkviolet", DarkViolet },
    .{ "deeppink", DeepPink },
    .{ "deepskyblue", DeepSkyBlue },
    .{ "dimgray", DimGray },
    .{ "dodgerblue", DodgerBlue },
    .{ "firebrick", Firebrick },
    .{ "floralwhite", FloralWhite },
    .{ "forestgreen", ForestGreen },
    .{ "fuchsia", Fuchsia },
    .{ "gainsboro", Gainsboro },
    .{ "ghostwhite", GhostWhite },
    .{ "gold", Gold },
    .{ "goldenrod", Goldenrod },
    .{ "gray", Gray },
    .{ "green", Green },
    .{ "greenyellow", GreenYellow },
    .{ "honeydew", Honeydew },
    .{ "hotpink", HotPink },
    .{ "indianred", IndianRed },
    .{ "indigo", Indigo },
    .{ "ivory", Ivory },
    .{ "khaki", Khaki },
    .{ "lavender", Lavender },
    .{ "lavenderblush", LavenderBlush },
    .{ "lawngreen", LawnGreen },
    .{ "lemonchiffon", LemonChiffon },
    .{ "lightblue", LightBlue },
    .{ "lightcoral", LightCoral },
    .{ "lightcyan", LightCyan },
    .{ "lightgoldenrodyellow", LightGoldenrodYellow },
    .{ "lightgray", LightGray },
    .{ "lightgreen", LightGreen },
    .{ "lightpink", LightPink },
    .{ "lightsalmon", LightSalmon },
    .{ "lightseagreen", LightSeaGreen },
    .{ "lightskyblue", LightSkyBlue },
    .{ "lightslategray", LightSlateGray },
    .{ "lightsteelblue", LightSteelBlue },
    .{ "lightyellow", LightYellow },
    .{ "lime", Lime },
    .{ "limegreen", LimeGreen },
    .{ "linen", Linen },
    .{ "magenta", Magenta },
    .{ "maroon", Maroon },
    .{ "mediumaquamarine", MediumAquamarine },
    .{ "mediumblue", MediumBlue },
    .{ "mediumorchid", MediumOrchid },
    .{ "mediumpurple", MediumPurple },
    .{ "mediumseagreen", MediumSeaGreen },
    .{ "mediumslateblue", MediumSlateBlue },
    .{ "mediumspringgreen", MediumSpringGreen },
    .{ "mediumturquoise", MediumTurquoise },
    .{ "mediumvioletred", MediumVioletRed },
    .{ "midnightblue", MidnightBlue },
    .{ "mintcream", MintCream },
    .{ "mistyrose", MistyRose },
    .{ "moccasin", Moccasin },
    .{ "navajowhite", NavajoWhite },
    .{ "navy", Navy },
    .{ "oldlace", OldLace },
    .{ "olive", Olive },
    .{ "olivedrab", OliveDrab },
    .{ "orange", Orange },
    .{ "orangered", OrangeRed },
    .{ "orchid", Orchid },
    .{ "palegoldenrod", PaleGoldenrod },
    .{ "palegreen", PaleGreen },
    .{ "paleturquoise", PaleTurquoise },
    .{ "palevioletred", PaleVioletRed },
    .{ "papayawhip", PapayaWhip },
    .{ "peachpuff", PeachPuff },
    .{ "peru", Peru },
    .{ "pink", Pink },
    .{ "plum", Plum },
    .{ "powderblue", PowderBlue },
    .{ "purple", Purple },
    .{ "red", Red },
    .{ "rosybrown", RosyBrown },
    .{ "royalblue", RoyalBlue },
    .{ "saddlebrown", SaddleBrown },
    .{ "salmon", Salmon },
    .{ "sandybrown", SandyBrown },
    .{ "seagreen", SeaGreen },
    .{ "seashell", SeaShell },
    .{ "sienna", Sienna },
    .{ "silver", Silver },
    .{ "skyblue", SkyBlue },
    .{ "slateblue", SlateBlue },
    .{ "slategray", SlateGray },
    .{ "snow", Snow },
    .{ "springgreen", SpringGreen },
    .{ "steelblue", SteelBlue },
    .{ "tan", Tan },
    .{ "teal", Teal },
    .{ "thistle", Thistle },
    .{ "tomato", Tomato },
    .{ "turquoise", Turquoise },
    .{ "violet", Violet },
    .{ "wheat", Wheat },
    .{ "white", White },
    .{ "whitesmoke", WhiteSmoke },
    .{ "yellow", Yellow },
    .{ "yellowgreen", YellowGreen },
});
