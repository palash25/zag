# ZAG (Zig ASCII Graph)

Zig ⚡ library and CLI tool to draw ASCII line graphs. ╰──╮
This is a port of the [go module](https://github.com/guptarohit/asciigraph) which was inspired from the original [asciichart](https://github.com/kroitor/asciichart) 

## Installation

- Add zag dependency to your `build.zig.zon` file:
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
- Add zag as a module to your `build.zig` file:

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
- A simple graph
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
- Mutiple series
- Multi coloured graphs
- A graph with legends

## Usage (CLI tool)


Port of the go module https://github.com/guptarohit/asciigraph