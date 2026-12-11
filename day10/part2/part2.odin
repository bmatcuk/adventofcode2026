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

Cost :: struct {
  g_score: int,
  f_score: int,
}

Step :: struct {
  positions: []Position,
  using cost: Cost,
}

PrevSteps :: struct {
  steps: map[string]Cost,
}

make_prev_steps :: proc() -> (prev_steps: PrevSteps) {
  prev_steps.steps = make(map[string]Cost)
  return prev_steps
}

clear_prev_steps :: proc(prev_steps: ^PrevSteps) {
  for k in prev_steps.steps do delete(k)
  clear(&prev_steps.steps)
}

destroy_prev_steps :: proc(prev_steps: ^PrevSteps) {
  for k in prev_steps.steps do delete(k)
  delete(prev_steps.steps)
}

get_cost_for_step :: proc(prev_steps: ^PrevSteps, positions: []Position) -> (cost: ^Cost, ok: bool) {
  // We cannot directly use a slice as a key in a map, but we can reuse the
  // slice's memory as a key!
  key := transmute(string)slice.to_bytes(positions)
  return &prev_steps.steps[key]
}

set_cost_for_step :: proc(prev_steps: ^PrevSteps, positions: []Position, cost: Cost) {
  // However, we need to clone this key to store a value in the map, because
  // the memory must outlive the slice.
  key := strings.clone(transmute(string)slice.to_bytes(positions))
  prev_steps.steps[key] = cost
}

taxicab_distance :: proc(a, b: Position) -> int {
  return abs(a.x - b.x) + abs(a.y - b.y)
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
  boards := make([dynamic]map[Position]struct{})
  starts := make([dynamic][dynamic]Position)
  ends := make([dynamic][dynamic]Position)
  append(&boards, make(map[Position]struct{}))
  append(&starts, make([dynamic]Position))
  append(&ends, make([dynamic]Position))
  defer {
    for &board in boards do delete(board)
    delete(boards)
  }
  defer {
    for &start in starts do delete(start)
    delete(starts)
  }
  defer {
    for &end in ends do delete(end)
    delete(ends)
  }

  lines := string(data)
  board_idx := 0
  y := 0
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 {
      append(&boards, make(map[Position]struct{}))
      append(&starts, make([dynamic]Position))
      append(&ends, make([dynamic]Position))
      board_idx += 1
      y = 0
      continue
    }

    for c, x in s {
      if c == '#' do continue
      if c == '.' {
        boards[board_idx][Position{x, y}] = {}
      } else if c == '@' {
        boards[board_idx][Position{x, y}] = {}
        append(&starts[board_idx], Position{x, y})
      } else if c == 'S' {
        boards[board_idx][Position{x, y}] = {}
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
  // starts[i] as correlating with ends[i].
  //
  // Since we need to run this simultaneously, we'll keep track of the "cost"
  // of previous steps using a slice of robot positions as a key in a map.
  // We'll use the maximum taxicab/Manhattan distance of each robot as the A*
  // heuristic.
  queue: pq.Priority_Queue(Step)
  pq.init(
    pq = &queue,
    less = proc(a, b: Step) -> bool {
      return a.f_score < b.f_score
    },
    swap = pq.default_swap_proc(Step),
  )
  defer {
    for pq.len(queue) > 0 {
      step := pq.pop(&queue)
      delete(step.positions)
    }
    pq.destroy(&queue)
  }

  prev_steps := make_prev_steps()
  defer destroy_prev_steps(&prev_steps)

  results := make([]int, len(boards))
  defer delete(results)
  for &board, board_idx in boards {
    start_positions := &starts[board_idx]
    end_positions := &ends[board_idx]
    assert(len(start_positions) == len(end_positions))

    positions := make([]Position, len(start_positions))
    defer delete(positions)

    // g_score and f_score will initialize to 0
    step := Step{positions = make([]Position, len(start_positions))}
    for start, idx in start_positions {
      end := end_positions[idx]
      step.f_score = max(step.f_score, taxicab_distance(start, end))
      step.positions[idx] = start
    }
    set_cost_for_step(&prev_steps, step.positions, step.cost)
    pq.push(&queue, step)

    for pq.len(queue) > 0 {
      step = pq.pop(&queue)
      defer delete(step.positions)

      done := true
      for pos, idx in step.positions {
        if pos != end_positions[idx] {
          done = false
          break
        }
      }
      if done {
        results[board_idx] += step.g_score
        break
      }

      // check for neighbors for each robot in the four cardinal directions
      g_score := step.g_score + 1
      for dx in -1..=1 {
        for dy in -1..=1 {
          if abs(dx) + abs(dy) != 1 do continue

          f_score := 0
          at_least_one_moved := false
          for pos, idx in step.positions {
            neighbor_pos := Position{x = pos.x + dx, y = pos.y + dy}
            if _, ok := &board[neighbor_pos]; ok {
              at_least_one_moved = true
              positions[idx] = neighbor_pos
            } else {
              positions[idx] = pos
            }
            f_score = max(f_score, taxicab_distance(positions[idx], end_positions[idx]))
          }

          if at_least_one_moved {
            next_step := Step{positions = slice.clone(positions), g_score = g_score, f_score = f_score + g_score}
            prev_cost, visited := get_cost_for_step(&prev_steps, positions)
            if !visited {
              set_cost_for_step(&prev_steps, positions, next_step.cost)
              pq.push(&queue, next_step)
            } else if g_score < prev_cost.g_score {
              prev_cost^ = next_step.cost
              pq.push(&queue, next_step)
            }
          }
        }
      }
    }


    clear_prev_steps(&prev_steps)

    for pq.len(queue) > 0 {
      step = pq.pop(&queue)
      delete(step.positions)
    }
    pq.clear(&queue)
  }

  // calculate result
  total := 1
  for result in results {
    total *= result
  }
  fmt.println("Result:", total)
}
