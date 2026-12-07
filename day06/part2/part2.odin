package main

import "core:fmt"
import "core:math/linalg"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

// I know the grid is 41x41 from playing with the data.
WIDTH :: 41
HEIGHT :: 41

MatrixOp :: enum{NOOP, ROTATE, FLIP_HORZ, FLIP_VERT}

Light :: struct {
  neighbors: [dynamic]int,
}

make_light :: proc() -> (light: Light) {
  light.neighbors = make([dynamic]int, 0, 4)
  return
}

destroy_light :: proc(light: Light) {
  delete(light.neighbors)
}

add_neighbor :: proc(light: ^Light, neighbor: int) {
  append(&light.neighbors, neighbor)
  assert(len(light.neighbors) <= 4)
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
  lights := make(map[int]Light)
  defer {
    for _, &light in lights {
      destroy_light(light)
    }
    delete(lights)
  }

  capture := regex.preallocate_capture()
  line_regex := regex.create(`^(\d+)-(.*)$`) or_else {}
  defer regex.destroy(capture)
  defer regex.destroy(line_regex)

  lines := string(data)
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    if _, ok := regex.match(line_regex, s, &capture); ok {
      id := strconv.parse_int(capture.groups[1], 10) or_continue
      neighbors := strings.split(capture.groups[2], ",") or_else nil
      defer delete(neighbors)

      if _, ok := lights[id]; !ok {
        lights[id] = make_light()
      }

      for neighbor in neighbors {
        neighbor_id := strconv.parse_int(neighbor, 10) or_continue
        add_neighbor(&lights[id], neighbor_id)

        if _, ok := lights[neighbor_id]; !ok {
          lights[neighbor_id] = make_light()
        }
        add_neighbor(&lights[neighbor_id], id)
      }
    }
  }

  // Build grid.
  // I make two assumptions: the grid is square, and every grid has a light.
  // Part 1 verified these assumptions.
  grid: [HEIGHT][WIDTH]int

  // place the first corner arbitrarily
  for id, &light in lights {
    if len(light.neighbors) == 2 {
      grid[0][0] = id
      grid[0][1] = light.neighbors[0]
      grid[1][0] = light.neighbors[1]
      break
    }
  }

  // place the first and second row
  for x := 1; x < WIDTH; x += 1 {
    light := &lights[grid[0][x]]
    for neighbor_id in light.neighbors {
      if neighbor_id == grid[0][x-1] do continue
      if x == WIDTH - 1 {
        // at the end of the row, I know that if the previous if was false,
        // there's only one other neighbor and it goes below
        grid[1][x] = neighbor_id
        break
      }

      neighbor := &lights[neighbor_id]
      if len(neighbor.neighbors) == 4 {
        // 4 neighbors must go below
        grid[1][x] = neighbor_id
      } else {
        // 2 or 3 neighbors go to the right
        grid[0][x+1] = neighbor_id
      }
    }
  }

  // place subsequent rows
  for y := 1; y < HEIGHT - 1; y += 1 {
    for x := 0; x < WIDTH; x += 1 {
      light := &lights[grid[y][x]]
      for neighbor_id in light.neighbors {
        // the neighbor below is the one that's not next to us
        if x > 0 && neighbor_id == grid[y][x-1] do continue
        if neighbor_id == grid[y-1][x] do continue
        if x < WIDTH - 1 && neighbor_id == grid[y][x+1] do continue
        grid[y+1][x] = neighbor_id
      }
    }
  }

  // find the positions of lights 1, 2, 3, and 2026
  light_positions: [4][3]int
  found := 0
  find_lights: for y := 0; y < HEIGHT; y += 1 {
    for x := 0; x < WIDTH; x += 1 {
      id := grid[y][x]
      if id <= 3 {
        light_positions[id - 1].x, light_positions[id - 1].y, light_positions[id - 1].z = x, y, 1
        found += 1
        if found == 4 do break find_lights
      } else if id == 2026 {
        light_positions[3].x, light_positions[3].y, light_positions[3].z = x, y, 1
        found += 1
        if found == 4 do break find_lights
      }
    }
  }

  // Now, to figure out how I need to rotate or flip my grid. Instead of
  // modifying the grid itself, I'm going to do some matrix math on the
  // coordinates I want to check. Luckily, odin has built-in support!
  //
  // To rotate around a point (pivot), I need a translation matrix, T1, to move
  // the matrix so that the pivot is centered. Then a rotation matrix, R. And
  // one more translation matrix, T2, to move it back. These matrices are
  // multiplied together in reverse order (M = T2 * R * T1).
  t1 := matrix[3, 3]int{
    1, 0, -(WIDTH / 2),
    0, 1, -(HEIGHT / 2),
    0, 0, 1,
  }
  r := matrix[3, 3]int{
    0, 1, 0,
    -1, 0, 0,
    0, 0, 1,
  }
  t2 := matrix[3, 3]int{
    1, 0, (WIDTH / 2),
    0, 1, (HEIGHT / 2),
    0, 0, 1,
  }
  r90 := t2 * r * t1

  // Flipping horizontally or vertically is basically the same, we just need a
  // reflection matrix, F, in the middle (M = T2 * F * T1).
  reflect_horz := matrix[3, 3]int{
    -1, 0, 0,
    0, 1, 0,
    0, 0, 1,
  }
  reflect_vert := matrix[3, 3]int{
    1, 0, 0,
    0, -1, 0,
    0, 0, 1,
  }
  f_horz := t2 * reflect_horz * t1
  f_vert := t2 * reflect_vert * t1

  // Now, I just need to try all the candidates: the 4 rotations, flip
  // horizontally and the 4 rotations, flip horizontally + vertically and the 4
  // rotations, and then flip vertically and the 4 rotations.
  candidates := []MatrixOp{
    MatrixOp.NOOP,        // try original orientation
    MatrixOp.ROTATE,      // 90deg
    MatrixOp.ROTATE,      // 180deg
    MatrixOp.ROTATE,      // 270deg
    MatrixOp.FLIP_HORZ,   // rotates again, then flips horizontally
    MatrixOp.ROTATE,      // flipped and 90degs
    MatrixOp.ROTATE,      // ...
    MatrixOp.ROTATE,      //
    MatrixOp.FLIP_VERT,   // rotates again, then flips horizontally
    MatrixOp.ROTATE,      // so it is flipped in both directions
    MatrixOp.ROTATE,      // ...
    MatrixOp.ROTATE,      // ...
    MatrixOp.FLIP_HORZ,   // rotates again, then flips horizontally
    MatrixOp.ROTATE,      // so now it's only flipped vertically
    MatrixOp.ROTATE,      // ...
    MatrixOp.ROTATE,      // ...
  }
  test_points := [3][3]int{
    {47, 30, 1},
    {29, 59, 1},
    {56, 35, 1},
  }
  m := matrix[3, 3]int{
    1, 0, 0,
    0, 1, 0,
    0, 0, 1,
  }
  final_translation := matrix[3, 3]int{
    1, 0, 0,
    0, 1, 0,
    0, 0, 1,
  }
  for candidate in candidates {
    #partial switch candidate {
    case MatrixOp.ROTATE: m *= r90
    case MatrixOp.FLIP_HORZ: m *= r90 * f_horz
    case MatrixOp.FLIP_VERT: m *= r90 * f_vert
    }

    // We want the coordinate of the first point to match light_positions[0]
    // from above, so calculate a translation matrix to make that work.
    p1 := m * test_points[0]
    final_translation[0, 2] = light_positions[0].x - p1.x
    final_translation[1, 2] = light_positions[0].y - p1.y

    // Test if the other points match using this translation matrix with the
    // existing rotated/flipped matrix
    if final_translation * m * test_points[1] == light_positions[1] && final_translation * m * test_points[2] == light_positions[2] {
      // Solution found!
      // Just need to solve Mx=b, which is x=inv(M)*b
      answer := linalg.inverse(final_translation * m) * light_positions[3]
      fmt.println(answer)
      break
    }
  }
}
