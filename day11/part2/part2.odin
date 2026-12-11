package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

Lt :: struct { num: int }
Gt :: struct { num: int }
Cond :: union { Lt, Gt }

Add :: struct { num: int }
Sub :: struct { num: int }
Op :: union { Add, Sub }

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

  instructions := make([dynamic]string)
  defer delete(instructions)

  lines := string(data)
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    append(&instructions, s)
  }
  slice.reverse(instructions[:])

  inputs := make(map[int]struct{})
  inputs[2026] = {}
  defer delete(inputs)

  condition: Cond
  op: Op
  for s in instructions {
    fmt.println(s)
    if _, ok := regex.match(lt_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      condition = Lt{num}
    } else if _, ok := regex.match(gt_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      condition = Gt{num}
    } else {
      condition = nil
    }

    if _, ok := regex.match(plus_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      op = Add{num}
    } else if _, ok := regex.match(minus_regex, s, &capture); ok {
      num := strconv.parse_int(capture.groups[1]) or_continue
      op = Sub{num}
    } else {
      assert(false)
    }

    new_inputs := make(map[int]struct{})
    defer {
      delete(inputs)
      inputs = new_inputs
    }

    for num in inputs {
      new_num := num
      switch v in op {
      case Add:
        new_num = num - v.num
      case Sub:
        new_num = v.num - num
      }

      switch v in condition {
      case Lt:
        if new_num < v.num {
          new_inputs[new_num] = {}
        }
        if num < v.num {
          new_inputs[num] = {}
        }
      case Gt:
        if new_num > v.num {
          new_inputs[new_num] = {}
        }
        if num > v.num {
          new_inputs[num] = {}
        }
      }
    }
    fmt.println(inputs, new_inputs)
  }
  fmt.println(len(inputs))
}
