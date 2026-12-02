package main

import "core:fmt"
import "core:os"
import "core:slice"

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // count each character in input
  char_cnt := make(map[u8]int)
  defer delete(char_cnt)
  for c in data {
    char_cnt[c] += 1
  }

  // The intuition here is that the optimal solution just sorts all of the r's
  // first, v's second, then b's, g's, y's, and o's last. This is because it
  // takes 6 moves to get from X to X, and 5 moves to get from r to v (or v to
  // b, and so on).
  //
  // We're mostly taking the count of each character and multiplying by 6.
  // However, we also need to consider the distance traveled when changing
  // letters. And the fact that our input might be missing some letters.
  distance := char_cnt['r'] * 6
  next_move := 5
  for c in "vbgyo" {
    if cnt, ok := char_cnt[u8(c)]; ok && cnt > 0 {
      distance += (cnt - 1) * 6 + next_move
      next_move = 5
    } else {
      next_move -= 1
    }
  }
  fmt.println("Distance:", distance)
}
