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

LEFT_HORZ_TILES :: [?]rune{'F', 'L', '-'}
RIGHT_HORZ_TILES :: [?]rune{'7', 'J', '-'}
TOP_VERT_TILES :: [?]rune{'F', '7', '|'}
BOTTOM_VERT_TILES :: [?]rune{'L', 'J', '|'}
UNKNOWN_TILES :: [?]rune{'.', '#'}

Position :: struct {
  x: int,
  y: int,
}

get_tile :: proc(board: ^map[Position]rune, pos: Position) -> rune {
  if pos.x < 0 || pos.x >= WIDTH || pos.y < 0 || pos.y >= HEIGHT {
    return '#'
  }
  if c, ok := board[pos]; ok {
    return c
  }
  return '.'
}

get_tile_neighbor :: proc(board: ^map[Position]rune, pos: Position, cs: ..rune) -> rune {
  c := get_tile(board, pos)
  if c == '.' || c == '#' do return c
  for v in cs {
    if c == v {
      return c
    }
  }
  return '#'
}

piece_next_to_walls :: proc(a, b: int) -> rune {
  switch a {
  case 0: // left wall
    switch b {
    case 1: // top wall
      return 'F'
    case 2: // right wall
      return '|'
    case 3: // bottom wall
      return 'L'
    }
  case 1: // top wall
    switch b {
    case 2: // right wall
      return '7'
    case 3: // bottom wall
      return '-'
    }
  case 2: // right wall
    switch b {
    case 3: // bottom wall
      return 'J'
    }
  }
  assert(false)
  return '.'
}

maybe_fill_tile :: proc(board: ^map[Position]rune, pos: Position, queue: ^[dynamic]Position, neighbors_to_tile: ^map[[4]rune]rune) {
  top := get_tile_neighbor(board, Position{pos.x, pos.y - 1}, 'F', '7', '|')
  right := get_tile_neighbor(board, Position{pos.x + 1, pos.y}, '7', 'J', '-')
  bottom := get_tile_neighbor(board, Position{pos.x, pos.y + 1}, 'L', 'J', '|')
  left := get_tile_neighbor(board, Position{pos.x - 1, pos.y}, 'F', 'L', '-')
  tiles := [4]rune{top, right, bottom, left}
  if r, ok := neighbors_to_tile[tiles]; ok {
    board[pos] = r
    append(queue, pos)
    return
  }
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
  queue := make([dynamic]Position)
  defer delete(board)
  defer delete(queue)

  lines := string(data)
  y := 0
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    for c, x in s {
      if c != '.' {
        board[Position{x, y}] = c
        append(&queue, Position{x, y})
      }
    }
    y += 1
  }

  // add corners
  if _, ok := board[Position{0, 0}]; !ok {
    board[Position{0, 0}] = 'F'
    append(&queue, Position{0, 0})
  }
  if _, ok := board[Position{WIDTH - 1, 0}]; !ok {
    board[Position{WIDTH - 1, 0}] = '7'
    append(&queue, Position{WIDTH - 1, 0})
  }
  if _, ok := board[Position{0, HEIGHT - 1}]; !ok {
    board[Position{0, HEIGHT - 1}] = 'L'
    append(&queue, Position{0, HEIGHT - 1})
  }
  if _, ok := board[Position{WIDTH - 1, HEIGHT - 1}]; !ok {
    board[Position{WIDTH - 1, HEIGHT - 1}] = 'J'
    append(&queue, Position{WIDTH - 1, HEIGHT - 1})
  }

  // build map of neighbors to inferred tile
  neighbors_to_tile := make(map[[4]rune]rune)
  defer delete(neighbors_to_tile)
  for a in TOP_VERT_TILES {
    for b in RIGHT_HORZ_TILES {
      for c in UNKNOWN_TILES {
        for d in UNKNOWN_TILES {
          neighbors_to_tile[{a, b, c, d}] = 'L'
        }
      }
    }
    for b in UNKNOWN_TILES {
      for c in BOTTOM_VERT_TILES {
        for d in UNKNOWN_TILES {
          neighbors_to_tile[{a, b, c, d}] = '|'
        }
      }
    }
    for b in UNKNOWN_TILES {
      for c in UNKNOWN_TILES {
        for d in LEFT_HORZ_TILES {
          neighbors_to_tile[{a, b, c, d}] = 'J'
        }
      }
    }
  }
  for a in UNKNOWN_TILES {
    for b in RIGHT_HORZ_TILES {
      for c in BOTTOM_VERT_TILES {
        for d in UNKNOWN_TILES {
          neighbors_to_tile[{a, b, c, d}] = 'F'
        }
      }
      for c in UNKNOWN_TILES {
        for d in LEFT_HORZ_TILES {
          neighbors_to_tile[{a, b, c, d}] = '-'
        }
      }
    }
  }
  for a in UNKNOWN_TILES {
    for b in UNKNOWN_TILES {
      for c in BOTTOM_VERT_TILES {
        for d in LEFT_HORZ_TILES {
          neighbors_to_tile[{a, b, c, d}] = '7'
        }
      }
    }
  }
  neighbors_to_tile[{'#', '#', '.', '.'}] = '7'
  neighbors_to_tile[{'#', '.', '#', '.'}] = '-'
  neighbors_to_tile[{'#', '.', '.', '#'}] = 'F'
  neighbors_to_tile[{'.', '#', '#', '.'}] = 'J'
  neighbors_to_tile[{'.', '#', '.', '#'}] = '|'
  neighbors_to_tile[{'.', '.', '#', '#'}] = 'L'
  for a in TOP_VERT_TILES {
    neighbors_to_tile[{a, '#', '#', '.'}] = 'J'
    neighbors_to_tile[{a, '#', '.', '#'}] = '|'
    neighbors_to_tile[{a, '.', '#', '#'}] = 'L'
  }
  for a in RIGHT_HORZ_TILES {
    neighbors_to_tile[{'#', a, '#', '.'}] = '-'
    neighbors_to_tile[{'#', a, '.', '#'}] = 'F'
    neighbors_to_tile[{'.', a, '#', '#'}] = 'L'
  }
  for a in BOTTOM_VERT_TILES {
    neighbors_to_tile[{'#', '#', a, '.'}] = '7'
    neighbors_to_tile[{'#', '.', a, '#'}] = 'F'
    neighbors_to_tile[{'.', '#', a, '#'}] = '|'
  }
  for a in LEFT_HORZ_TILES {
    neighbors_to_tile[{'#', '#', '.', a}] = '7'
    neighbors_to_tile[{'#', '.', '#', a}] = '-'
    neighbors_to_tile[{'.', '#', '#', a}] = 'J'
  }

  // make inferences
  for len(queue) > 0 {
    pos := pop(&queue)
    c := board[pos] or_continue
    assert(c != '.')
    if top := get_tile(&board, Position{pos.x, pos.y - 1}); top == '.' do maybe_fill_tile(&board, Position{pos.x, pos.y - 1}, &queue, &neighbors_to_tile)
    if right := get_tile(&board, Position{pos.x + 1, pos.y}); right == '.' do maybe_fill_tile(&board, Position{pos.x + 1, pos.y}, &queue, &neighbors_to_tile)
    if bottom := get_tile(&board, Position{pos.x, pos.y + 1}); bottom == '.' do maybe_fill_tile(&board, Position{pos.x, pos.y + 1}, &queue, &neighbors_to_tile)
    if left := get_tile(&board, Position{pos.x - 1, pos.y}); left == '.' do maybe_fill_tile(&board, Position{pos.x - 1, pos.y}, &queue, &neighbors_to_tile)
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
}
