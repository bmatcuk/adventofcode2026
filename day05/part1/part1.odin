package main

import "base:runtime"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:text/regex"

// Types of buttons
Operator :: enum{Mul, Div}
MathButton :: struct{op: Operator, v: int}
ConvertButton :: struct{from, to: int}
UnaryButton :: enum{Oct, Bksp}
Button :: union {
  int,
  MathButton,
  ConvertButton,
  UnaryButton,
}

// Partial permutation iterator
PartialPermutationIterator :: struct($T: typeid) {
  items: []T,
  n: int,
  permutation: []T,
  idxs: []int,
  done: bool,
}

make_partial_permutation_iter :: proc(
  items: []$T,
  n: int,
  allocator := context.allocator,
  loc := #caller_location,
) -> (iter: PartialPermutationIterator(T), error: runtime.Allocator_Error) #optional_allocator_error {
  assert(n > 0 && n <= len(items))
  iter.items = items
  iter.n = n
  iter.permutation = make([]T, n, allocator, loc) or_return
  iter.idxs = make([]int, n, allocator, loc) or_return
  for i in 0..<(n-1) {
    iter.permutation[i] = items[0]
    iter.idxs[i] = 0
  }
  iter.idxs[n-1] = -1
  return
}

destroy_partial_permutation_iter :: proc(
  iter: PartialPermutationIterator($T),
  allocator := context.allocator,
) {
  delete(iter.permutation)
  delete(iter.idxs)
}

partial_permute :: proc(iter: ^PartialPermutationIterator($T)) -> (items: []T, ok: bool) {
  if iter.done do return iter.permutation, false

  for i := iter.n - 1; i >= 0; i -= 1 {
    iter.idxs[i] += 1
    if iter.idxs[i] < len(iter.items) {
      iter.permutation[i] = iter.items[iter.idxs[i]]
      return iter.permutation, true
    }
    iter.idxs[i] = 0
    iter.permutation[i] = iter.items[0]
  }
  iter.done = true
  return iter.permutation, false
}

// Run a series of button presses and return the result
run_buttons :: proc(buttons: []Button) -> int {
  acc := 0
  for button in buttons {
    switch v in button {
    case int:
      acc = acc * 10 + v
    case MathButton:
      switch v.op {
      case Operator.Mul: acc *= v.v
      case Operator.Div: acc /= v.v
      }
    case ConvertButton:
      orig := acc
      if orig == v.from {
        acc = v.to
      } else {
        acc = 0
        for i := 1; orig > 0; i *= 10 {
          r := orig % 10
          acc += i * (r == v.from ? v.to : r)
          orig /= 10
        }
      }
    case UnaryButton:
      switch v {
      case UnaryButton.Bksp: acc /= 10
      case UnaryButton.Oct:
        orig := acc
        acc = 0
        for i := 1; orig > 0; i *= 10 {
          acc += i * (orig % 8)
          orig /= 8
        }
      }
    }
  }
  return acc
}

main :: proc() {
  // input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // parse input
  button_strings := strings.split(strings.trim_space(string(data)), " ") or_else nil
  buttons := make([]Button, len(button_strings))
  defer delete(button_strings)
  defer delete(buttons)

  capture := regex.preallocate_capture()
  num_regex := regex.create(`^\[(\d+)\]$`) or_else {}
  math_regex := regex.create(`^\[([*/])(\d+)\]$`) or_else {}
  convert_regex := regex.create(`^\[(\d+)->(\d+)\]$`) or_else {}
  unary_regex := regex.create(`^\[(oct|bksp)\]$`) or_else {}
  defer regex.destroy(capture)
  defer regex.destroy(num_regex)
  defer regex.destroy(math_regex)
  defer regex.destroy(convert_regex)
  defer regex.destroy(unary_regex)

  for s, idx in button_strings {
    if _, ok := regex.match(num_regex, s, &capture); ok {
      buttons[idx] = strconv.parse_int(capture.groups[1], 10) or_continue
    } else if _, ok := regex.match(math_regex, s, &capture); ok {
      v := strconv.parse_int(capture.groups[2], 10) or_continue
      switch capture.groups[1] {
      case "*": buttons[idx] = MathButton{Operator.Mul, v}
      case "/": buttons[idx] = MathButton{Operator.Div, v}
      }
    } else if _, ok := regex.match(convert_regex, s, &capture); ok {
      from := strconv.parse_int(capture.groups[1], 10) or_continue
      to := strconv.parse_int(capture.groups[2], 10) or_continue
      buttons[idx] = ConvertButton{from, to}
    } else if _, ok := regex.match(unary_regex, s, &capture); ok {
      switch capture.groups[1] {
      case "oct": buttons[idx] = UnaryButton.Oct
      case "bksp": buttons[idx] = UnaryButton.Bksp
      }
    }
  }

  // run
  numbers := make(map[int]struct{})
  numbers[0] = {}
  defer delete(numbers)
  for n in 1..=3 {
    iter := make_partial_permutation_iter(buttons, n)
    defer destroy_partial_permutation_iter(iter)
    for {
      button_permutation := partial_permute(&iter) or_break
      result := run_buttons(button_permutation)
      numbers[result] = {}
    }
  }

  result := 0
  for uniq_num in numbers {
    result += uniq_num
  }
  fmt.println("Result:", result)
}
