package main

import pq "core:container/priority_queue"
import "core:fmt"
import "core:os"
import "core:slice"
import "core:strings"

Position :: struct {
  x: int,
  y: int,
}

Node :: struct {
  g_score: int,
  f_score: int,
}

NodeAndPosition :: struct {
  using node: Node,
  using pos: Position,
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
  boards := make([dynamic]map[Position]Node)
  starts := make([dynamic][dynamic]Position)
  ends := make([dynamic][dynamic]Position)
  append(&boards, make(map[Position]Node))
  append(&starts, make([dynamic]Position))
  append(&ends, make([dynamic]Position))
  defer {
    for &board in boards {
      delete(board)
    }
    delete(boards)
  }
  defer {
    for &start in starts {
      delete(start)
    }
    delete(starts)
  }
  defer {
    for &end in ends {
      delete(end)
    }
    delete(ends)
  }

  lines := string(data)
  board_idx := 0
  y := 0
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 {
      append(&boards, make(map[Position]Node))
      append(&starts, make([dynamic]Position))
      append(&ends, make([dynamic]Position))
      board_idx += 1
      y = 0
      continue
    }

    for c, x in s {
      if c == '#' do continue
      if c == '.' {
        boards[board_idx][Position{x, y}] = Node{g_score = max(int), f_score = max(int)}
      } else if c == '@' {
        boards[board_idx][Position{x, y}] = Node{g_score = 0, f_score = 0}
        append(&starts[board_idx], Position{x, y})
      } else if c == 'S' {
        boards[board_idx][Position{x, y}] = Node{g_score = max(int), f_score = max(int)}
        append(&ends[board_idx], Position{x, y})
      }
    }
    y += 1
  }

  // Run A* on each board
  // Each board has multiple robots, each with a corresponding end position.
  // But, these robots and end positions are separated by a wall, so, we don't
  // need to worry about the robots running into eaoch other. We just need to
  // worry about running A* on multiple robots simultaneously.
  //
  // Looking at the input, the end position of each robot is down and to the
  // right of their starting position. Also: each robot starts on the same row,
  // and ends on the same row. And, the start is always in the top left; the
  // end is always in the bottom right. So, essentially, we can just treat each
  // starts[i] as correlating with ends[i] and run A* separately.
  queue: pq.Priority_Queue(NodeAndPosition)
  pq.init(
    pq = &queue,
    less = proc(a, b: NodeAndPosition) -> bool {
      return a.f_score < b.f_score
    },
    swap = pq.default_swap_proc(NodeAndPosition),
  )
  defer pq.destroy(&queue)

  results := make([]int, len(boards))
  defer delete(results)
  for &board, board_idx in boards {
    start_positions := &starts[board_idx]
    end_positions := &ends[board_idx]
    assert(len(start_positions) == len(end_positions))

    for start, idx in start_positions {
      start_node := &board[start] or_else nil
      end := end_positions[idx]
      assert(start_node != nil)

      // f_score is the g_score (0 for the start node) plus the
      // taxicab/Manhattan distance to the end.
      start_node.f_score = abs(start.x - end.x) + abs(start.y - end.y)
      pq.push(&queue, NodeAndPosition{node = start_node^, pos = start})

      for pq.len(queue) > 0 {
        node_and_position := pq.pop(&queue)
        if node_and_position.pos == end {
          results[board_idx] += node_and_position.g_score
          break
        }

        // get neighbors
        // We can calculate the new g_score as being one higher than our
        // current g_score, as the "cost" of moving to a neighbor is always 1.
        // Likewise, we can calculate the f_score as being one higher than our
        // current f_score, and then adjusted by -dx/-dy for the neighbors.
        // This is because the taxicab distance didn't change, but the g_score
        // went up by 1. Adjusting by -dx/-dy accounts for the way the taxicab
        // distance does change: moving right (dx>0), brings us closer to the
        // end (-dx), etc. We know this because we know that the start point is
        // always in the top left of our maps; the end point is always in the
        // bottom right.
        g_score := node_and_position.g_score + 1
        f_score := node_and_position.f_score + 1
        for dx in -1..=1 {
          for dy in -1..=1 {
            if abs(dx) + abs(dy) != 1 do continue

            neighbor_pos := Position{x = node_and_position.x + dx, y = node_and_position.y + dy}
            if neighbor, ok := &board[neighbor_pos]; ok {
              if g_score < neighbor.g_score {
                neighbor.g_score = g_score
                neighbor.f_score = f_score - dx - dy
                pq.push(&queue, NodeAndPosition{node = neighbor^, pos = neighbor_pos})
              }
            }
          }
        }
      }

      pq.clear(&queue)
    }
  }

  // calculate result
  total := 1
  for result in results {
    total *= result
  }
  fmt.println("Result:", total)
}
