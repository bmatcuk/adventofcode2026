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
Extends :: struct {
  from: string,
  to: string,
}
Or :: struct {
  conditions: [dynamic]^Node,
}
Equal :: struct {
  to: string,
}
Node :: union { Position, RelativePosition, Between, Extends, Or, Equal }

make_position :: proc(x, y: int) -> Node {
  return Position{x, y}
}
make_relative_position :: proc(from: string, dx, dy: int, allocator := context.allocator, loc := #caller_location) -> Node {
  return RelativePosition{strings.clone(from, allocator, loc), dx, dy}
}
make_between :: proc(a, b: string, allocator := context.allocator, loc := #caller_location) -> Node {
  return Between{strings.clone(a, allocator, loc), strings.clone(b, allocator, loc)}
}
make_extends :: proc(from, to: string, allocator := context.allocator, loc := #caller_location) -> Node {
  return Extends{strings.clone(from, allocator, loc), strings.clone(to, allocator, loc)}
}
make_or :: proc(a, b: Node, allocator := context.allocator, loc := #caller_location) -> Node {
  node := Or{make([dynamic]^Node)}
  append(&node.conditions, new_clone(a, allocator, loc))
  append(&node.conditions, new_clone(b, allocator, loc))
  return node
}
make_equal :: proc(to: string, allocator := context.allocator, loc := #caller_location) -> Node {
  return Equal{strings.clone(to, allocator, loc)}
}

destroy_node :: proc(node: Node) {
  #partial switch v in node {
  case RelativePosition:
    delete(v.from)
  case Between:
    delete(v.a)
    delete(v.b)
  case Extends:
    delete(v.from)
    delete(v.to)
  case Or:
    for node in v.conditions {
      destroy_node(node^)
      free(node)
    }
    delete(v.conditions)
  case Equal:
    delete(v.to)
  }
}

add_node :: proc(nodes: ^map[string]Node, name: string, node: Node) {
  if current_node, exists := &nodes[name]; exists {
    if or, is_or := &current_node.(Or); is_or {
      append(&or.conditions, new_clone(node))
    } else {
      nodes[name] = make_or(current_node^, node)
    }
  } else {
    nodes[name] = node
  }
}

create_equal_nodes :: proc(nodes: ^map[string]Node) {
  entries := slice.map_entries(nodes^) or_else nil
  assert(nodes != nil)
  for entry in entries {
    v := entry.value
    if node, is_or := &v.(Or); is_or {
      for i := 0; i < len(node.conditions) - 1; i += 1 {
        for j := i + 1; j < len(node.conditions); j += 1 {
          compare_equivalence(nodes, node.conditions[i], node.conditions[j])
        }
      }
    }
  }
}

compare_equivalence :: proc(nodes: ^map[string]Node, a, b: ^Node) {
  #partial switch a in a {
  case RelativePosition:
    if b, ok := &b.(RelativePosition); ok {
      if a.dx == b.dx && a.dy == b.dy {
        add_node(nodes, a.from, make_equal(b.from))
        add_node(nodes, b.from, make_equal(a.from))
      }
    }
  case Between:
    if b, ok := &b.(Between); ok {
      if a.a == b.a {
        add_node(nodes, a.b, make_equal(b.b))
        add_node(nodes, b.b, make_equal(a.b))
      } else if a.a == b.b {
        add_node(nodes, a.b, make_equal(b.a))
        add_node(nodes, b.a, make_equal(a.b))
      } else if a.b == b.a {
        add_node(nodes, a.a, make_equal(b.b))
        add_node(nodes, b.b, make_equal(a.a))
      } else if a.b == b.b {
        add_node(nodes, a.a, make_equal(b.a))
        add_node(nodes, b.a, make_equal(a.a))
      }
    }
  case Extends:
    if b, ok := &b.(Extends); ok {
      if a.from == b.from {
        add_node(nodes, a.to, make_equal(b.to))
        add_node(nodes, b.to, make_equal(a.to))
      } else if a.to == b.to {
        add_node(nodes, a.from, make_equal(b.from))
        add_node(nodes, b.from, make_equal(a.from))
      }
    }
  }
}

find_position :: proc(nodes: ^map[string]Node, name: string, visited: ^map[string]struct{}) -> (pos: Position, ok: bool) {
  if _, visited := visited[name]; visited {
    return pos, false
  }
  node := nodes[name] or_return
  visited[name] = {}

  fmt.println("Finding position of", name, "with node:", node)
  pos, ok = find_position_of_node(nodes, node, visited)
  delete_key(visited, name)
  if !ok do return

  fmt.println("Found position of", name, ":", pos)
  destroy_node(nodes[name])
  nodes[name] = pos
  return pos, true
}

find_position_of_node :: proc(nodes: ^map[string]Node, node: Node, visited: ^map[string]struct{}) -> (pos: Position, ok: bool) {
  switch v in node {
  case Position:
    return v, true
  case RelativePosition:
    from_pos := find_position(nodes, v.from, visited) or_return
    return Position{from_pos.x + v.dx, from_pos.y + v.dy}, true
  case Between:
    a_pos := find_position(nodes, v.a, visited) or_return
    b_pos := find_position(nodes, v.b, visited) or_return
    return Position{(a_pos.x + b_pos.x) / 2, (a_pos.y + b_pos.y) / 2}, true
  case Extends:
    from_pos := find_position(nodes, v.from, visited) or_return
    to_pos := find_position(nodes, v.to, visited) or_return
    return Position{2 * to_pos.x - from_pos.x, 2 * to_pos.y - from_pos.y}, true
  case Or:
    for or in v.conditions {
      if pos, ok := find_position_of_node(nodes, or^, visited); ok {
        return pos, true
      }
    }
  case Equal:
    return find_position(nodes, v.to, visited)
  }
  return pos, false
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
      add_node(&nodes, name, make_position(x, y))
    } else if _, ok := regex.match(relative_position_regex, s, &capture); ok {
      name := capture.groups[1]
      dx := strconv.parse_int(capture.groups[2][0] == '+' ? capture.groups[2][1:] : capture.groups[2]) or_continue
      dy := strconv.parse_int(capture.groups[3][0] == '+' ? capture.groups[3][1:] : capture.groups[3]) or_continue
      from := capture.groups[4]
      add_node(&nodes, name, make_relative_position(from, dx, dy))
      add_node(&nodes, from, make_relative_position(name, -dx, -dy))
    } else if _, ok := regex.match(between_regex, s, &capture); ok {
      name := capture.groups[1]
      a := capture.groups[2]
      b := capture.groups[3]
      add_node(&nodes, name, make_between(a, b))
      add_node(&nodes, a, make_extends(b, name))
      add_node(&nodes, b, make_extends(a, name))
    }
  }
  create_equal_nodes(&nodes)

  // find position of X
  visited := make(map[string]struct{})
  defer delete(visited)
  if pos, has_answer := find_position(&nodes, "X", &visited); has_answer {
    fmt.println("X is at:", pos.x, pos.y)
  }
}
