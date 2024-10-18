# ZAG (Zig ASCII Graph) 🦎 📈

Zig ⚡ library and CLI tool to draw ASCII line graphs. ╰──╮
This is a port of the [go module](https://github.com/guptarohit/asciigraph) which was inspired from the original [asciichart](https://github.com/kroitor/asciichart) 

## Installation

Add zag dependency to your `build.zig.zon` file:
```zig
.{
    // ...
    .dependencies = .{
        .zag = .{
            .path = "../../projects/zag",
        },
    },
}

```

Add zag as a module to your `build.zig` file:

```zig
const std = @import("std");

pub fn build(b: *std.Build) void {
    // define your exe or lib module
    // const exe = ...
    const zag = b.dependency("zag", .{});
    exe.root_module.addImport("zag", zag.module("zag"));
}
```

## Usage (Library)

#### A simple graph
```zig
const std = @import("std");
const zag = @import("zag");
const config = zag.Config;

pub fn main() !void {
    var cfg = config{ .height = 13 };
    const graph_str = try zag.Plot(&[_]f64{
        2, 1, 1,  2, -2,
        5, 7, 11, 3, 7,
        1,
    }, &cfg);
    std.debug.print("{s}", .{graph_str});
}
```

```shell
 11.00 ┤      ╭╮   
 10.00 ┤      ││   
  9.00 ┤      ││   
  8.00 ┤      ││   
  7.00 ┤     ╭╯│╭╮ 
  6.00 ┤     │ │││ 
  5.00 ┤    ╭╯ │││ 
  4.00 ┤    │  │││ 
  3.00 ┤    │  ╰╯│ 
  2.00 ┼╮ ╭╮│    │ 
  1.00 ┤╰─╯││    ╰ 
  0.00 ┤   ││      
 -1.00 ┤   ││      
 -2.00 ┤   ╰╯      
```

#### Discontinuous graphs
```zig
const std = @import("std");
const math = std.math;
const zag = @import("zag");
const config = zag.Config;

pub fn main() !void {
    var cfg = config{};
    const graph_str = try zag.Plot(&[_]f64{
        0,             0,             1, 1,
        math.nan(f64), math.nan(f64), 3, 3,
        4,
    }, &cfg);
    std.debug.print("{s}", .{graph_str});
}
```

```shell
4.00 ┤       ╭
3.00 ┤     ╶─╯
2.00 ┤        
1.00 ┤ ╭─╴    
0.00 ┼─╯   
```


#### Mutiple series
```zig
const std = @import("std");
const zag = @import("zag");
const config = zag.Config;

pub fn main() !void {
    var cfg = config{ .width = 21 };
    const graph_str = try zag.PlotMany(&[_][]const f64{
        &[_]f64{ 0, 1, 0 },
        &[_]f64{ 2, 3, 4, 3, 2 },
        &[_]f64{ 4, 5, 6, 7, 6, 5, 4 },
    }, &cfg);
    std.debug.print("{s}", .{graph_str});
}
```

```shell
7.00 ┤        ╭──╮         
6.00 ┤    ╭───╯  ╰───╮     
5.00 ┤ ╭──╯          ╰──╮  
4.00 ┼─╯  ╭───╮         ╰─ 
3.00 ┤ ╭──╯   ╰──╮         
2.00 ┼─╯         ╰──╮      
1.00 ┤ ╭───╮        ╰╮     
0.00 ┼─╯   ╰─────────╰──── 
```

Zag also supports various options to customise the graphs. For example:

#### Set custom height, width and caption
```zig
const std = @import("std");
const zag = @import("zag");
const config = zag.Config;

pub fn main() !void {
    var cfg = config{
        .width = 30,
        .height = 5,
        .caption = "Plot with custom height and width",
    };
    const graph_str = try zag.Plot(&[_]f64{
        0.3189989805,  0.149949026,
        0.30142492354, 0.195129182935,
        0.3142492354,  0.1674974513,
        0.3142492354,  0.1474974513,
        0.3047974513,
    }, &cfg);
    std.debug.print("{s}", .{graph_str});
}
```

```shell
0.32 ┼╮            ╭─╮     ╭╮     ╭ 
0.28 ┤╰╮    ╭─╮   ╭╯ │    ╭╯│    ╭╯ 
0.25 ┤ ╰╮  ╭╯ ╰╮ ╭╯  ╰╮  ╭╯ ╰╮   │  
0.22 ┤  │ ╭╯   ╰─╯    ╰╮╭╯   ╰╮ ╭╯  
0.18 ┤  ╰─╯            ╰╯     ╰─╯   
0.15 ┤                              
     Plot with custom height and width
```

#### Set custom precision
```zig
const std = @import("std");
const math = std.math;
const zag = @import("zag");
const config = zag.Config;

pub fn main() !void {
    var cfg = config{.width = 45, .height = 5, .precision = 5};
    const graph_str = try zag.Plot(&[_]f64{
        -0.000018527,  -0.021,        -0.00123,
        0.00000021312, -0.0434321234, -0.032413241234,
        0.0000234234,
    }, &cfg);
    std.debug.print("{s}", .{graph_str});
}
```

```shell
 0.000023 ┼─╮           ╭────────╮                    ╭ 
-0.008668 ┤ ╰──╮     ╭──╯        ╰─╮                ╭─╯ 
-0.017359 ┤    ╰─────╯             ╰╮             ╭─╯   
-0.026050 ┤                         ╰─╮         ╭─╯     
-0.034741 ┤                           ╰╮   ╭────╯       
-0.043432 ┤                            ╰───╯            
```

#### Set custom bounds

```zig
const std = @import("std");
const math = std.math;
const zag = @import("zag");
const config = zag.Config;

// Bounds are only overriden if they are a part of a superset of y-axis values,
// if not the graph stays as is and bounds are essentially ignored.
// Don't expect the graph to be redacted if supplying bounds.
pub fn main() !void {
    var cfg = config{
        .lower_bound = @constCast(&@as(f64, -3)),
        .upper_bound = @constCast(&@as(f64, 13)),
    };
    const graph_str = try zag.Plot(&[_]f64{
            2, 1, 1, 2, -2, 5, 7, 11, 3, 7, 4,
            5, 6, 9, 4, 0,  6, 1, 5,  3, 6, 2,
    }, &cfg);
    std.debug.print("{s}", .{graph_str});
}
```

```shell
13.00 ┤                      
12.00 ┤                      
11.00 ┤      ╭╮              
10.00 ┤      ││              
 9.00 ┤      ││    ╭╮        
 8.00 ┤      ││    ││        
 7.00 ┤     ╭╯│╭╮  ││        
 6.00 ┤     │ │││ ╭╯│ ╭╮  ╭╮ 
 5.00 ┤    ╭╯ │││╭╯ │ ││╭╮││ 
 4.00 ┤    │  ││╰╯  ╰╮││││││ 
 3.00 ┤    │  ╰╯     ││││╰╯│ 
 2.00 ┼╮ ╭╮│         ││││  ╰ 
 1.00 ┤╰─╯││         ││╰╯    
 0.00 ┤   ││         ╰╯      
-1.00 ┤   ││                 
-2.00 ┤   ╰╯                 
-3.00 ┤                      
```

## Usage (CLI tool)
