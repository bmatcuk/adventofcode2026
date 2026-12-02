#+feature dynamic-literals
package main

import "core:fmt"
import "core:os"
import "core:slice"

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // this maps roygbv to an index
  char_to_idx := map[u8]int{'r' = 0, 'o' = 1, 'y' = 2, 'g' = 3, 'b' = 4, 'v' = 5}
  defer delete(char_to_idx)

  // this 2d array starts with an index the current position, then the index
  // that you want to move to, and tells you how far you move to get there
  distance_map := [6][6]int{
    {6, 1, 2, 3, 4, 5},
    {5, 6, 1, 2, 3, 4},
    {4, 5, 6, 1, 2, 3},
    {3, 4, 5, 6, 1, 2},
    {2, 3, 4, 5, 6, 1},
    {1, 2, 3, 4, 5, 6},
  }

  // calculate total distance
  position := 0
  distance := 0
  for c in data {
    idx := char_to_idx[c] or_continue
    distance += distance_map[position][idx]
    position = idx
  }
  fmt.println("Distance:", distance)
}
