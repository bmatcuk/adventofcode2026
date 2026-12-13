package main

import pq "core:container/priority_queue"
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

Range :: struct {
  min: int,
  max: int,
}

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

  inputs := make([dynamic]Range)
  append(&inputs, Range{2026, 2026})
  defer delete(inputs)

  new_ranges: pq.Priority_Queue(Range)
  pq.init(
    pq = &new_ranges,
    less = proc(a, b: Range) -> bool {
      return a.min < b.min
    },
    swap = pq.default_swap_proc(Range),
  )
  defer pq.destroy(&new_ranges)

  condition: Cond
  op: Op
  for s in instructions {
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

    for &range in inputs {
      new_range := Range{}
      switch v in op {
      case Add:
        new_range.min = range.min - v.num
        new_range.max = range.max - v.num
      case Sub:
        new_range.min = v.num - range.max
        new_range.max = v.num - range.min
      }

      store_old_range := true
      switch v in condition {
      case Lt:
        range.min = max(range.min, v.num)
        new_range.max = min(new_range.max, v.num - 1)
      case Gt:
        range.max = min(range.max, v.num)
        new_range.min = max(new_range.min, v.num + 1)
      case:
        store_old_range = false
      }

      if (store_old_range && range.min <= range.max) {
        pq.push(&new_ranges, range)
      }
      if (new_range.min <= new_range.max) {
        pq.push(&new_ranges, new_range)
      }
    }

    assert(pq.len(new_ranges) > 0)
    clear(&inputs)
    range := pq.pop(&new_ranges)
    for pq.len(new_ranges) > 0 {
      next_range := pq.pop(&new_ranges)
      if next_range.min - 1 <= range.max {
        // since new_ranges is sorted by min, we already know
        // range.min is <= next_range.min
        range.max = max(range.max, next_range.max)
      } else {
        append(&inputs, range)
        range = next_range
      }
    }
    append(&inputs, range)
  }

  result := 0
  for range in inputs {
    result += range.max - range.min + 1
  }
  fmt.println(result)
}
