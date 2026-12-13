package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

Position :: struct {
  x: f32,
  y: f32,
}

Equation :: struct {
  variables: map[string]f32,
  equals: Position,
}

pos_minus :: proc(a, b: Position) -> Position {
  return Position{a.x - b.x, a.y - b.y}
}

pos_prod :: proc(pos: Position, multiplied_by: f32) -> Position {
  return Position{pos.x * multiplied_by, pos.y * multiplied_by}
}

pos_div :: proc(pos: Position, divided_by: f32) -> Position {
  return Position{pos.x / divided_by, pos.y / divided_by}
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
  nodes := make(map[string]struct{})
  values := make(map[string]Position)
  equations := make([dynamic]Equation)
  defer delete(nodes)
  defer delete(values)
  defer {
    for &eq in equations {
      delete(eq.variables)
    }
    delete(equations)
  }

  capture := regex.preallocate_capture()
  position_regex := regex.create(`^(\w+) is at (-?\d+),(-?\d+)$`) or_else {}
  relative_position_regex := regex.create(`^(\w+) is ([+-]\d+),([+-]\d+) from (\w+)$`) or_else {}
  between_regex := regex.create(`^(\w+) is between (\w+) and (\w+)$`) or_else {}
  defer regex.destroy(capture)
  defer regex.destroy(position_regex)
  defer regex.destroy(relative_position_regex)
  defer regex.destroy(between_regex)

  lines := string(data)
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    if _, ok := regex.match(position_regex, s, &capture); ok {
      name := capture.groups[1]
      x := strconv.parse_int(capture.groups[2]) or_continue
      y := strconv.parse_int(capture.groups[3]) or_continue
      values[name] = Position{f32(x), f32(y)}
    } else if _, ok := regex.match(relative_position_regex, s, &capture); ok {
      name := capture.groups[1]
      dx := strconv.parse_int(capture.groups[2][0] == '+' ? capture.groups[2][1:] : capture.groups[2]) or_continue
      dy := strconv.parse_int(capture.groups[3][0] == '+' ? capture.groups[3][1:] : capture.groups[3]) or_continue
      from := capture.groups[4]
      eq := Equation{variables = make(map[string]f32), equals = Position{f32(dx), f32(dy)}}
      eq.variables[name] = 1.0
      eq.variables[from] = -1.0
      append(&equations, eq)
      nodes[name] = {}
      nodes[from] = {}
    } else if _, ok := regex.match(between_regex, s, &capture); ok {
      name := capture.groups[1]
      a := capture.groups[2]
      b := capture.groups[3]
      eq := Equation{variables = make(map[string]f32), equals = Position{}}
      eq.variables[name] = 1.0
      eq.variables[a] = -0.5
      eq.variables[b] = -0.5
      append(&equations, eq)
      nodes[name] = {}
      nodes[a] = {}
      nodes[b] = {}
    }
  }

  // Remove known values from the nodes we need to eliminate
  for name in values {
    delete_key(&nodes, name)
  }

  // Gaussian Elimination
  assert(len(equations) > 1)
  epsilon := f32(1.0e-6)
  eq_idx := 0
  for node in nodes {
    // find the "best" pivot for this node - that is the equation where this
    // node has the largest value
    pivot_idx := eq_idx
    pivot_value: f32
    for test_idx in eq_idx..<len(equations) {
      v := abs(equations[test_idx].variables[node])
      if v > pivot_value {
        pivot_idx = test_idx
        pivot_value = v
      }
    }

    // this variable has been eliminated - skip
    if pivot_value < epsilon do continue

    // swap the best pivot to eq_idx, if necessary
    if pivot_idx != eq_idx do equations[eq_idx], equations[pivot_idx] = equations[pivot_idx], equations[eq_idx]

    // reduce rows below
    pivot := &equations[eq_idx]
    for &eq in equations[eq_idx + 1:] {
      f := eq.variables[node] or_continue
      f /= pivot.variables[node]
      for col, v in pivot.variables {
        if col == node || abs(v) < epsilon do continue
        eq.variables[col] -= v * f
      }
      delete_key(&eq.variables, node)
      eq.equals = pos_minus(eq.equals, pos_prod(pivot.equals, f))
    }

    eq_idx += 1
    if eq_idx + 1 >= len(equations) do break
  }

  // back substitution
  solve_for := make([dynamic]string)
  solve_coef: f32
  defer delete(solve_for)
  for i := len(equations) - 1; i >= 0; i -= 1 {
    eq := &equations[i]
    for node, coef in eq.variables {
      if abs(coef) < epsilon do continue
      if v, ok := values[node]; ok {
        eq.equals = pos_minus(eq.equals, pos_prod(v, coef))
      } else {
        append(&solve_for, node)
        solve_coef = coef
      }
    }
    if len(solve_for) == 1 {
      values[solve_for[0]] = pos_div(eq.equals, solve_coef)
      if solve_for[0] == "X" do break
    }
    clear(&solve_for)
  }

  if v, ok := values["X"]; ok {
    fmt.println(v)
  } else {
    fmt.println("failed to solve the system - run it again, lol")
  }
}
