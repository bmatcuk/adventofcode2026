#+feature dynamic-literals
package main

import "core:fmt"
import "core:math/linalg"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

// from looking at the data
WIDTH :: 140
HEIGHT :: 140

Position :: struct {
  x: int,
  y: int,
}

NeighborTile :: enum{Vert, Horz, Wall, Open}

get_tile :: proc(board: ^map[Position]rune, pos: Position) -> rune {
  if pos.x < 0 || pos.x >= WIDTH || pos.y < 0 || pos.y >= HEIGHT {
    return '#'
  }
  if c, ok := board[pos]; ok {
    return c
  }
  return '.'
}

get_tile_neighbor :: proc(board: ^map[Position]rune, pos: Position, target_tile: NeighborTile, cs: ..rune) -> NeighborTile {
  c := get_tile(board, pos)
  if c == '.' do return NeighborTile.Open
  if c == '#' do return NeighborTile.Wall
  for v in cs {
    if c == v {
      return target_tile
    }
  }
  return NeighborTile.Wall
}

merge_connection :: proc(connections: ^map[Position]Position, a: Position, b: Position) {
  // this assumes a and b are neighbors
  root_a := connections[a] or_else a
  root_b := connections[b] or_else b
  connections[root_a] = root_b
  connections[root_b] = root_a
  if root_a != a {
    delete_key(connections, a)
  }
  if root_b != b {
    delete_key(connections, b)
  }
}

find_connections_empty_pos :: proc(board: ^map[Position]rune, connections: ^map[Position]Position, from, one_end: Position) -> Maybe(Position) {
  connection := connections[from] or_else from
  r := board[connection]
  if r == 'J' || r == '|' || r == 'L' {
    test_pos := Position{connection.x, connection.y - 1}
    if test_pos != one_end && get_tile(board, test_pos) == '.' do return test_pos
  }
  if r == 'F' || r == '-' || r == 'L' {
    test_pos := Position{connection.x + 1, connection.y}
    if test_pos != one_end && get_tile(board, test_pos) == '.' do return test_pos
  }
  if r == '7' || r == '|' || r == 'F' {
    test_pos := Position{connection.x, connection.y + 1}
    if test_pos != one_end && get_tile(board, test_pos) == '.' do return test_pos
  }
  if r == '7' || r == '-' || r == 'J' {
    test_pos := Position{connection.x - 1, connection.y}
    if test_pos != one_end && get_tile(board, test_pos) == '.' do return test_pos
  }
  return nil
}

maybe_fill_tile :: proc(board: ^map[Position]rune, pos: Position, queue: ^[dynamic]Position, connections: ^map[Position]Position, unresolved: ^map[Position]struct{}) -> bool {
  top_pos := Position{pos.x, pos.y - 1}
  right_pos := Position{pos.x + 1, pos.y}
  bottom_pos := Position{pos.x, pos.y + 1}
  left_pos := Position{pos.x - 1, pos.y}
  top := get_tile_neighbor(board, top_pos, NeighborTile.Vert, 'F', '7', '|')
  right := get_tile_neighbor(board, right_pos, NeighborTile.Horz, '7', 'J', '-')
  bottom := get_tile_neighbor(board, bottom_pos, NeighborTile.Vert, 'L', 'J', '|')
  left := get_tile_neighbor(board, left_pos, NeighborTile.Horz, 'F', 'L', '-')
  connect_a := pos
  connect_b := pos
  result := '.'
  if top == NeighborTile.Vert {
    connect_a = top_pos
    if right == NeighborTile.Horz {
      connect_b = right_pos
      result = 'L'
    } else if bottom == NeighborTile.Vert {
      connect_b = bottom_pos
      result = '|'
    } else if left == NeighborTile.Horz {
      connect_b = left_pos
      result = 'J'
    }
  } else if right == NeighborTile.Horz {
    connect_a = right_pos
    if bottom == NeighborTile.Vert {
      connect_b = bottom_pos
      result = 'F'
    } else if left == NeighborTile.Horz {
      connect_b = left_pos
      result = '-'
    }
  } else if bottom == NeighborTile.Vert {
    connect_a = bottom_pos
    if left == NeighborTile.Horz {
      connect_b = left_pos
      result = '7'
    }
  }
  if result == '.' {
    // Cannot connect two tiles, but two walls can force a piece. There even
    // may be a single connection we can make if it's two walls and a
    // connection. We can infer a wall if the two ends of a connection are
    // adjacent. Because, otherwise, connecting them would create a loop.
    //
    // First, find if one of the four directions connect.
    from := pos
    if top == NeighborTile.Vert {
      from = top_pos
    } else if right == NeighborTile.Horz {
      from = right_pos
    } else if bottom == NeighborTile.Vert {
      from = bottom_pos
    } else if left == NeighborTile.Horz {
      from = left_pos
    }

    // Next, find the other end of the connection. If it's adjacent, we can
    // pretend it is a wall.
    if from != pos {
      if connection_end, ok := find_connections_empty_pos(board, connections, from, pos).?; ok {
        switch connection_end {
        case top_pos: top = NeighborTile.Wall
        case right_pos: right = NeighborTile.Wall
        case bottom_pos: bottom = NeighborTile.Wall
        case left_pos: left = NeighborTile.Wall
        }
      }
    }

    connect_a = pos
    if top == NeighborTile.Wall {
      if right == NeighborTile.Wall {
        result = '7'
        if left == NeighborTile.Horz {
          connect_b = left_pos
        } else if bottom == NeighborTile.Vert {
          connect_b = bottom_pos
        }
      } else if bottom == NeighborTile.Wall {
        result = '-'
        if left == NeighborTile.Horz {
          connect_b = left_pos
        } else if right == NeighborTile.Horz {
          connect_b = right_pos
        }
      } else if left == NeighborTile.Wall {
        result = 'F'
        if right == NeighborTile.Horz {
          connect_b = right_pos
        } else if bottom == NeighborTile.Vert {
          connect_b = bottom_pos
        }
      }
    } else if right == NeighborTile.Wall {
      if bottom == NeighborTile.Wall {
        result = 'J'
        if left == NeighborTile.Horz {
          connect_b = left_pos
        } else if top == NeighborTile.Vert {
          connect_b = top_pos
        }
      } else if left == NeighborTile.Wall {
        result = '|'
        if top == NeighborTile.Vert {
          connect_b = top_pos
        } else if bottom == NeighborTile.Vert {
          connect_b = bottom_pos
        }
      }
    } else if bottom == NeighborTile.Wall {
      if left == NeighborTile.Wall {
        result = 'L'
        if top == NeighborTile.Vert {
          connect_b = top_pos
        } else if right == NeighborTile.Horz {
          connect_b = right_pos
        }
      }
    }
  }
  if result != '.' {
    board[pos] = result
    append(queue, pos)
    delete_key(unresolved, pos)
    if connect_a != connect_b {
      merge_connection(connections, connect_a, connect_b)
    }
    return true
  }
  return false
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
  board := make(map[Position]rune)
  connections := make(map[Position]Position)
  queue := make([dynamic]Position)
  unresolved := make(map[Position]struct{})
  defer delete(board)
  defer delete(connections)
  defer delete(queue)
  defer delete(unresolved)

  lines := string(data)
  y := 0
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    for c, x in s {
      if c != '.' {
        pos := Position{x, y}
        board[pos] = c
        append(&queue, pos)

        // only need to check top and left because we are scanning left to
        // right, top to bottom
        if c == 'L' || c == '|' || c == 'J' {
          if top := get_tile_neighbor(&board, Position{x, y - 1}, NeighborTile.Vert, 'F', '7', '|'); top == NeighborTile.Vert {
            merge_connection(&connections, pos, Position{x, y - 1})
          }
        }
        if c == 'J' || c == '-' || c == '7' {
          if left := get_tile_neighbor(&board, Position{x - 1, y}, NeighborTile.Horz, 'F', 'L', '-'); left == NeighborTile.Horz {
            merge_connection(&connections, pos, Position{x - 1, y})
          }
        }
      } else {
        unresolved[Position{x, y}] = {}
      }
    }
    y += 1
  }

  // add corners
  // This was cause the code below to fill in the corners.
  append(&queue, Position{-1, 0})
  append(&queue, Position{WIDTH, 0})
  append(&queue, Position{0, -1})
  append(&queue, Position{0, HEIGHT})

  // make inferences
  for len(queue) > 0 {
    pos := pop(&queue)
    c := board[pos] or_continue
    assert(c != '.')

    for try_again := true; try_again; {
      try_again = false
      if top := get_tile(&board, Position{pos.x, pos.y - 1}); top == '.' do try_again |= maybe_fill_tile(&board, Position{pos.x, pos.y - 1}, &queue, &connections, &unresolved)
      if right := get_tile(&board, Position{pos.x + 1, pos.y}); right == '.' do try_again |= maybe_fill_tile(&board, Position{pos.x + 1, pos.y}, &queue, &connections, &unresolved)
      if bottom := get_tile(&board, Position{pos.x, pos.y + 1}); bottom == '.' do try_again |= maybe_fill_tile(&board, Position{pos.x, pos.y + 1}, &queue, &connections, &unresolved)
      if left := get_tile(&board, Position{pos.x - 1, pos.y}); left == '.' do try_again |= maybe_fill_tile(&board, Position{pos.x - 1, pos.y}, &queue, &connections, &unresolved)
    }
  }

  last_remaining := len(unresolved)
  for len(unresolved) > 0 {
    remaining := slice.map_keys(unresolved) or_else nil
    for pos in remaining {
      maybe_fill_tile(&board, pos, &queue, &connections, &unresolved)
    }
    if len(unresolved) == last_remaining {
      fmt.println("No progress made, remaining:", len(unresolved))
      break
    }
    last_remaining = len(unresolved)
  }

  // print board
  for y := 0; y < HEIGHT; y += 1 {
    for x := 0; x < WIDTH; x += 1 {
      c := get_tile(&board, Position{x, y})
      fmt.print(c)
    }
    fmt.println("")
  }

  // calculate result
  costs := map[rune]int{
    '|' = 2,
    '-' = 3,
    'F' = 5,
    '7' = 7,
    'L' = 11,
    'J' = 13,
  };
  defer delete(costs)
  total_cost := 0
  for pos, c in board {
    cost := costs[c] or_continue
    total_cost += cost * (1000 * pos.x + pos.y + 1)
  }
  fmt.println(total_cost)
  fmt.println(len(unresolved))
  fmt.println(len(connections))
}
