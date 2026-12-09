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
  seed_regex := regex.create(`^Seed: (.*)$`) or_else {}
  start_regex := regex.create(`^Password start: (\d+)$`) or_else {}
  length_regex := regex.create(`^Password length: (\d+)$`) or_else {}
  defer regex.destroy(capture)
  defer regex.destroy(seed_regex)
  defer regex.destroy(start_regex)
  defer regex.destroy(length_regex)

  lines := string(data)
  seed: string
  password_start: int
  password_length: int
  defer if seed != "" do delete(seed)
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    if _, ok := regex.match(seed_regex, s, &capture); ok {
      seed = strings.clone(capture.groups[1]) or_continue
    } else if _, ok := regex.match(start_regex, s, &capture); ok {
      password_start = strconv.parse_int(capture.groups[1]) or_continue
    } else if _, ok := regex.match(length_regex, s, &capture); ok {
      password_length = strconv.parse_int(capture.groups[1]) or_continue
    }
  }

  // generate the password
  min_length := password_start + password_length
  password_builder := strings.builder_make()
  strings.write_string(&password_builder, seed)
  defer strings.builder_destroy(&password_builder)
  for i := 0; len(password_builder.buf) < min_length; i += 1 {
    section := slice.clone(password_builder.buf[i:i + i + 1]) or_continue
    defer delete(section)

    slice.reverse(section)
    strings.write_string(&password_builder, string(section))
  }

  s := strings.to_string(password_builder)
  password := strings.substring(s, password_start - 1, password_start + password_length - 1) or_else ""
  fmt.println(password)
}
