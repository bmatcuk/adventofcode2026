package main

import "core:slice"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

WIDTH :: 141
HEIGHT :: 141
Row_Set :: bit_set[0..<WIDTH; [18]u8]

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // parse input
  lines := string(data)
  trees_by_row: [HEIGHT]Row_Set
  y := 0
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue
    for c, x in s {
      if c == '#' {
        trees_by_row[y] += {x}
      }
    }
    y += 1
  }

  // count squares
  count := 0
  for y in 0..<(HEIGHT - 1) {
    for x in 0..<(WIDTH - 1) {
      if x in trees_by_row[y] {
        for x2 in (x + 1)..<WIDTH {
          if x2 in trees_by_row[y] {
            // The x and x2 loops above could be modified to prevent the need
            // to check if y2 < HEIGHT, but this is plenty fast and I don't
            // feel like thinking about it.
            y2 := y + (x2 - x)
            if y2 < HEIGHT && x in trees_by_row[y2] && x2 in trees_by_row[y2] {
              count += 1
            }
          }
        }
      }
    }
  }
  fmt.println("Count:", count)
}
