package main

import "core:slice"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // parse input
  ids := make([dynamic]int)
  lines := string(data)
  defer delete(ids)
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    n := strconv.parse_int(s, 10) or_continue
    append(&ids, n)
  }

  // count each id
  id_count := make(map[int]int)
  defer delete(id_count)
  for id in ids {
    id_count[id] += 1
  }

  // sort counts
  entries := slice.map_entries(id_count) or_else nil
  assert(entries != nil)
  defer delete(entries)
  slice.reverse_sort_by(entries, proc(a, b: slice.Map_Entry(int, int)) -> bool {
    return a.value < b.value
  })

  // result
  fmt.println(slice.reduce(entries[:3], 1, proc(acc: int, entry: slice.Map_Entry(int, int)) -> int {
    return acc * entry.key
  }))
}
