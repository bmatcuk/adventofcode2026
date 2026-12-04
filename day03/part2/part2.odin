package main

import "core:slice"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

Tree :: bit_field u32 {
  x: i16 | 16,
  y: i16 | 16,
}

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // Parse input and save trees in a set
  // I'm also saving them into an array because I want the original order and
  // Odin doesn't guarantee the order of a map's keys.
  trees := make(map[Tree]struct{})
  tree_list := make([dynamic]Tree)
  defer delete(trees)
  defer delete(tree_list)

  y := 0
  lines := string(data)
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    for c, x in s {
      if c == '#' {
        tree := Tree{x = i16(x), y = i16(y)}
        trees[tree] = {}
        append(&tree_list, tree)
      }
    }
    y += 1
  }

  // count squares
  // Considering every pair of trees as potential corners, check if the other
  // two corners are also trees. Because we know that tree_list is sorted by y,
  // then x, we can avoid counting the same square more than once by treating
  // tree1 and tree2 as the top trees.
  count := 0
  for tree1, i in tree_list {
    for tree2 in tree_list[i+1:] {
      diffx := tree2.x - tree1.x
      diffy := tree2.y - tree1.y
      if diffx < 0 {
        diffx = -diffx
        diffy = -diffy
      }

      // compute position of the bottom two trees
      tree3 := Tree{x = tree1.x - diffy, y = tree1.y + diffx}
      tree4 := Tree{x = tree2.x - diffy, y = tree2.y + diffx}
      if min(u32(tree3), u32(tree4)) < max(u32(tree1), u32(tree2)) do continue
      if _, ok := trees[tree3]; !ok do continue
      if _, ok := trees[tree4]; !ok do continue

      count += 1
    }
  }
  fmt.println("Count:", count)
}
