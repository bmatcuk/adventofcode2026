package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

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

find_common_neighbor :: proc(light1, light2: ^Light, not_id: int) -> int {
  for id in light1.neighbors {
    if id != not_id && slice.contains(light2.neighbors[:], id) do return id
  }
  assert(false)
  return -1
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

  // Find center node
  // I make two assumptions: the grid is square, and every grid location has a
  // light. If these hold true, I can walk from the corner lights diagonally
  // until I find the center.
  corners: [4]int
  corner_neighbors: [4][2]int
  corner_idx := 0
  for id, &light in lights {
    if len(light.neighbors) == 2 {
      assert(corner_idx < 4)
      corners[corner_idx] = id
      corner_neighbors[corner_idx][0] = light.neighbors[0]
      corner_neighbors[corner_idx][1] = light.neighbors[1]
      corner_idx += 1
    }
  }
  assert(corner_idx == 4)

  for corners[0] != corners[1] || corners[0] != corners[2] || corners[0] != corners[3] {
    for corner_idx = 0; corner_idx < 4; corner_idx += 1 {
      neighbor1_id := corner_neighbors[corner_idx][0]
      neighbor2_id := corner_neighbors[corner_idx][1]
      neighbor1 := &lights[neighbor1_id]
      neighbor2 := &lights[neighbor2_id]

      common_neighbor_id := find_common_neighbor(neighbor1, neighbor2, corners[corner_idx])
      common_neighbor := &lights[common_neighbor_id]
      corners[corner_idx] = common_neighbor_id

      new_neighbors_idx := 0
      for id in common_neighbor.neighbors {
        if id != neighbor1_id && id != neighbor2_id {
          corner_neighbors[corner_idx][new_neighbors_idx] = id
          new_neighbors_idx += 1
        }
      }
      assert(new_neighbors_idx == 2)
    }
  }

  fmt.println("Middle:", corners[0])
}
