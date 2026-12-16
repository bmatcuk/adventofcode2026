package main

import "core:slice"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

// Each room and recursive room is 19x19.
INPUT :: "../input.txt"
WIDTH :: 19
HEIGHT :: 19
RECURSIVE_EXPANSIONS :: 8
// INPUT :: "../sample.txt"
// WIDTH :: 5
// HEIGHT :: 5
// RECURSIVE_EXPANSIONS :: 1

// The entrances and exits to each room are at the same location.
Compass :: enum{Up, Right, Down, Left}
@(rodata)
Entrances := [Compass][2]int {
  .Up =    { WIDTH / 2, 0 },
  .Right = { WIDTH - 1, HEIGHT / 2 },
  .Down =  { WIDTH / 2, HEIGHT - 1 },
  .Left =  { 0        , HEIGHT / 2 },
}
@(rodata)
Directions := [Compass][2]int {
  .Up =    { 0, -1 },
  .Right = { 1, 0 },
  .Down =  { 0, 1 },
  .Left =  { -1, 0 },
}
Exits := [Compass][2]int {
  .Up    = Entrances[.Up]    + Directions[.Up],
  .Right = Entrances[.Right] + Directions[.Right],
  .Down  = Entrances[.Down]  + Directions[.Down],
  .Left  = Entrances[.Left]  + Directions[.Left],
}
@(rodata)
FlipDirection := [Compass]Compass {
  .Up = Compass.Down,
  .Right = Compass.Left,
  .Down = Compass.Up,
  .Left = Compass.Right,
}

ParseStep :: enum{Name, RecursiveRoom, Room}

TraverseStep :: struct{
  pos: [2]int,
  from: Compass,
}

has_entrance :: proc(room: ^[HEIGHT]string, cost: ^map[u8][Compass][Compass]Maybe(u128), pos: [2]int, entrance_direction: Compass) -> bool {
  if pos.x < 0 || pos.x >= WIDTH || pos.y < 0 || pos.y >= HEIGHT do return false
  room_name := room[pos.y][pos.x]
  paths_at_pos := cost[room_name][entrance_direction]
  for exit_direction in Compass {
    if paths_at_pos[exit_direction] != nil do return true
  }
  return false
}

traverse :: proc(rooms: ^map[u8][HEIGHT]string, cost, new_cost: ^map[u8][Compass][Compass]Maybe(u128)) {
  queue := make([dynamic]TraverseStep)
  defer delete(queue)
  for name, &room in rooms {
    new_cost_for_room: [Compass][Compass]Maybe(u128)
    for entrance_side in Compass {
      // Does the room have an entrance on this side?
      current := TraverseStep{Entrances[entrance_side], entrance_side}
      if !has_entrance(&room, cost, current.pos, entrance_side) do continue

      // The maps are small. We're just doing a simple flood-fill.
      maze_cost: [WIDTH][HEIGHT]Maybe(u128)
      maze_cost[current.pos.x][current.pos.y] = 0
      append(&queue, current)
      for len(queue) > 0 {
        current = pop(&queue)
        room_name_at_current := room[current.pos.y][current.pos.x]
        paths_at_current := cost[room_name_at_current][current.from]
        cost_at_current := maze_cost[current.pos.x][current.pos.y].? or_continue
        for exit_direction in Compass {
          // Find the cost to exit in this direction.
          // Continue if there is no exit in this direction.
          cost_to_exit := paths_at_current[exit_direction].? or_continue

          // Check if the tile we want to move to is off the map at an exit. If
          // it is, we can record the new cost. Note that we are essentially
          // taking one additional step off the map. In the mundane maps, this
          // adds 1 to the cost, which will need to be subtracted off.
          pos := current.pos + Directions[exit_direction]
          if pos == Exits[exit_direction] {
            exit_cost := cost_at_current + cost_to_exit
            if past_cost, ok := new_cost_for_room[entrance_side][exit_direction].?; !ok || exit_cost < past_cost {
              new_cost_for_room[entrance_side][exit_direction] = exit_cost
            }
            continue
          }

          // Check if the tile we want to move to has an entrance in the
          // opposite direction, ie, if we're exiting East, the room to the
          // right must have a West entrance.
          flip_direction := FlipDirection[exit_direction]
          if !has_entrance(&room, cost, pos, flip_direction) do continue

          // Compute cost to enter the next tile
          cost_at_pos := cost_at_current + cost_to_exit
          if past_cost, ok := maze_cost[pos.x][pos.y].?; !ok || cost_at_pos < past_cost {
            maze_cost[pos.x][pos.y] = cost_at_pos
            append(&queue, TraverseStep{pos, flip_direction})
          }
        }
      }
    }
    new_cost[name] = new_cost_for_room
  }
}

main :: proc() {
  // read input
  data, err := os.read_entire_file(INPUT, context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // parse input
  recursive_rooms := make(map[u8][HEIGHT]string)
  rooms := make(map[u8][HEIGHT]string)
  defer {
    for _, a in recursive_rooms {
      for v in a {
        delete(v)
      }
    }
    delete(recursive_rooms)
  }
  defer {
    for _, a in rooms {
      for v in a {
        delete(v)
      }
    }
    delete(rooms)
  }

  lines := string(data)
  step := ParseStep.Name
  name: u8
  room: [HEIGHT]string
  y := 0
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    switch step {
    case ParseStep.Name:
      name = s[6]
      step = ParseStep.RecursiveRoom
    case ParseStep.RecursiveRoom:
      room[y] = strings.clone(s)
      y += 1
      if y >= HEIGHT {
        recursive_rooms[name] = room
        step = ParseStep.Room
        y = 0
      }
    case ParseStep.Room:
      room[y] = strings.clone(s)
      y += 1
      if y >= HEIGHT {
        rooms[name] = room
        step = ParseStep.Name
        y = 0
      }
    }
  }

  // Initialize the cost map.
  // The keys to the map are the name of a room. The value is an array mapping
  // the "cost" of traversing from entry to exit. For the first iteration, we
  // need to compute the cost of traversing the "mundane" rooms. So, by
  // initializing this map with the "room" '.', we can reuse the same algo for
  // each recursive step, including the initial step. The '.' "room" has a cost
  // of only 1 to traverse any tile. The '#' "room" cannot be traversed, so
  // it'll be initialized to nils.
  initial_cost := make(map[u8][Compass][Compass]Maybe(u128))
  initial_cost['.'] = [Compass][Compass]Maybe(u128){
    .Up =    { .Up = nil, .Right = 1,   .Down = 1,   .Left = 1 },
    .Right = { .Up = 1,   .Right = nil, .Down = 1,   .Left = 1 },
    .Down =  { .Up = 1,   .Right = 1,   .Down = nil, .Left = 1 },
    .Left =  { .Up = 1,   .Right = 1,   .Down = 1,   .Left = nil },
  }
  initial_cost['#'] = [Compass][Compass]Maybe(u128){}
  defer delete(initial_cost)

  // Run the algo.
  cost := make(map[u8][Compass][Compass]Maybe(u128))
  defer delete(cost)

  // I'm running the recursive iteration one extra time. Technically, I only
  // need to run the last iteration on T, but it's fast enough I don't care to
  // run them all.
  traverse(&rooms, &initial_cost, &cost)
  for _ in 0..=RECURSIVE_EXPANSIONS {
    new_cost := make(map[u8][Compass][Compass]Maybe(u128))
    traverse(&recursive_rooms, &cost, &new_cost)
    delete(cost)
    cost = new_cost
  }

  // The answer is the cost of traversing room T from left to right, minus 1
  // because we add one to the costs in the algo. See comments there.
  fmt.println(cost['T'][.Left][.Right].? - 1)
}
