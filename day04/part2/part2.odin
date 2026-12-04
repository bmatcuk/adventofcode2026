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

  // parse input
  lines := string(data)
  barcode_builder := strings.builder_make()
  defer strings.builder_destroy(&barcode_builder)
  line_loop: for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    strings.write_string(&barcode_builder, s)
  }

  // gather input into a single, long string
  barcode := strings.to_string(barcode_builder)

  // calculate result
  barcode_len := len(barcode)
  count := barcode_len
  window_loop: for window in 1..<barcode_len {
    for i in 0..<window {
      init := barcode[i]
      for j := i + window; j < barcode_len; j += window {
        if barcode[j] == init || barcode[j] == '?' do continue
        if init == '?' {
          init = barcode[j]
        } else {
          continue window_loop
        }
      }
    }

    count = window
    break
  }

  // result
  fmt.println("Count:", count)
}
