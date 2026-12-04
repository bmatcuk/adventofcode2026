package main

import "core:fmt"
import "core:os"
import "core:strings"

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // parse input and calculate results
  lines := string(data)
  count := 0
  line_loop: for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    slen := len(s)
    window_loop: for window in 1..<slen {
      for i in 0..<window {
        init := s[i]
        for j := i + window; j < slen; j += window {
          if s[j] == init || s[j] == '?' do continue
          if init == '?' {
            init = s[j]
          } else {
            continue window_loop
          }
        }
      }

      count += window
      continue line_loop
    }
    count += len(s)
  }

  // result
  fmt.println("Count:", count)
}
