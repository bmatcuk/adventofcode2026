package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

Position :: struct {
  x: int,
  y: int,
}
RelativePosition :: struct {
  from: string,
  dx: int,
  dy: int,
}
Between :: struct {
  a: string,
  b: string,
}
Node :: union { Position, RelativePosition, Between }

make_position :: proc(x, y: int) -> Node {
  pos := Position{x, y}
  return pos
}
make_relative_position :: proc(from: string, dx, dy: int, allocator := context.allocator, loc := #caller_location) -> Node {
  rel_pos := RelativePosition{strings.clone(from, allocator, loc), dx, dy}
  return rel_pos
}
make_between :: proc(a, b: string, allocator := context.allocator, loc := #caller_location) -> Node {
  between := Between{strings.clone(a, allocator, loc), strings.clone(b, allocator, loc)}
  return between
}
make_node :: proc{
  make_position,
  make_relative_position,
  make_between,
}

destroy_node :: proc(node: Node) {
  #partial switch v in node {
  case RelativePosition:
    delete(v.from)
  case Between:
    delete(v.a)
    delete(v.b)
  }
}

find_position :: proc(nodes: ^map[string]Node, name: string) -> Position {
  node, ok := nodes[name]
  assert(ok)

  switch v in node {
  case Position:
    return v
  case RelativePosition:
    from_pos := find_position(nodes, v.from)
    return Position{from_pos.x + v.dx, from_pos.y + v.dy}
  case Between:
    a_pos := find_position(nodes, v.a)
    b_pos := find_position(nodes, v.b)
    return Position{(a_pos.x + b_pos.x) / 2, (a_pos.y + b_pos.y) / 2}
  }
  assert(false)
  return Position{}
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
  nodes := make(map[string]Node)
  defer {
    for _, &node in nodes {
      destroy_node(node)
    }
    delete(nodes)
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
      nodes[name] = make_position(x, y)
    } else if _, ok := regex.match(relative_position_regex, s, &capture); ok {
      name := capture.groups[1]
      dx := strconv.parse_int(capture.groups[2][0] == '+' ? capture.groups[2][1:] : capture.groups[2]) or_continue
      dy := strconv.parse_int(capture.groups[3][0] == '+' ? capture.groups[3][1:] : capture.groups[3]) or_continue
      from := capture.groups[4]
      nodes[name] = make_relative_position(from, dx, dy)
    } else if _, ok := regex.match(between_regex, s, &capture); ok {
      name := capture.groups[1]
      a := capture.groups[2]
      b := capture.groups[3]
      nodes[name] = make_between(a, b)
    }
  }

  // find position of SHOVEL
  pos := find_position(&nodes, "SHOVEL")
  fmt.println("SHOVEL is at:", pos.x, pos.y)
}
