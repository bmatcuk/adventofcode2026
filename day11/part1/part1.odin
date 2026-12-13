package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // parse input
  capture := regex.preallocate_capture()
  plus_regex := regex.create(`^acc = acc \+ (-?\d+)`) or_else {}
  minus_regex := regex.create(`^acc = (-?\d+) - acc`) or_else {}
  lt_regex := regex.create(`if acc < (-?\d+)$`) or_else {}
  gt_regex := regex.create(`if acc > (-?\d+)$`) or_else {}

  lines := string(data)
  acc := 2026
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    if _, ok := regex.match(lt_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      if acc >= num do continue
    } else if _, ok := regex.match(gt_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      if acc <= num do continue
    }

    if _, ok := regex.match(plus_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      acc += num
    } else if _, ok := regex.match(minus_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      acc = num - acc
    } else {
      assert(false)
    }
  }
  fmt.println(acc)
}
