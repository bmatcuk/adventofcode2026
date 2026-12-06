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

// Run a button press
run_button :: proc(button: Button, acc: int) -> int {
  result := acc
  switch v in button {
  case int:
    result = result * 10 + v
  case MathButton:
    switch v.op {
    case Operator.Mul: result *= v.v
    case Operator.Div: result /= v.v
    }
  case ConvertButton:
    orig := result
    if orig == v.from {
      result = v.to
    } else {
      result = 0
      for i := 1; orig > 0; i *= 10 {
        r := orig % 10
        result += i * (r == v.from ? v.to : r)
        orig /= 10
      }
    }
  case UnaryButton:
    switch v {
    case UnaryButton.Bksp: result /= 10
    case UnaryButton.Oct:
      orig := result
      result = 0
      for i := 1; orig > 0; i *= 10 {
        result += i * (orig % 8)
        orig /= 8
      }
    }
  }
  if result > 9999 do return acc
  return result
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
  queue := make([dynamic]int)
  numbers := make(map[int]struct{})
  append(&queue, 0)
  numbers[0] = {}
  defer delete(queue)
  defer delete(numbers)
  for len(queue) > 0 {
    acc := pop(&queue)
    for button in buttons {
      result := run_button(button, acc)
      if result not_in numbers {
        numbers[result] = {}
        append(&queue, result)
      }
    }
  }

  result := 0
  for uniq_num in numbers {
    result += uniq_num
  }
  fmt.println("Result:", result)
}
