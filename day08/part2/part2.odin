package main

import "core:fmt"
import "core:os"
import "core:math"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:text/regex"

main :: proc() {
  // read input
  data, err := os.read_entire_file("../input.txt", context.allocator)
  if err != nil {
    fmt.eprintln("Error opening file:", err)
    os.exit(1)
  }
  defer delete(data)

  // parse input
  capture := regex.preallocate_capture()
  seed_regex := regex.create(`^Seed: (.*)$`) or_else {}
  start_regex := regex.create(`^Password start: (\d+)$`) or_else {}
  length_regex := regex.create(`^Password length: (\d+)$`) or_else {}
  defer regex.destroy(capture)
  defer regex.destroy(seed_regex)
  defer regex.destroy(start_regex)
  defer regex.destroy(length_regex)

  lines := string(data)
  seed: string
  password_start: i64
  password_length: i64
  defer if seed != "" do delete(seed)
  for line in strings.split_lines_iterator(&lines) {
    s := strings.trim_space(line)
    if len(s) == 0 do continue

    if _, ok := regex.match(seed_regex, s, &capture); ok {
      seed = strings.clone(capture.groups[1]) or_continue
    } else if _, ok := regex.match(start_regex, s, &capture); ok {
      password_start = strconv.parse_i64(capture.groups[1]) or_continue
    } else if _, ok := regex.match(length_regex, s, &capture); ok {
      password_length = strconv.parse_i64(capture.groups[1]) or_continue
    }
  }

  // generate the password
  password := make([]u8, password_length)
  defer delete(password)

  password_start += 100_000_000_000_000
  l0 := i64(len(seed))
  for i in 0..<password_length {
    // L(N) is the length after step N, with N=0 being the seed length.
    //   L(N) = L(0) + (N * (N + 1)) / 2
    //        = 0.5N^2 + 0.5N + L(0)
    //
    // R(I) is the minimum required N to have length I. This is calculated by
    // solving L(R(I)) >= I+1:
    //   0.5R(I)^2 + 0.5R(I) + L(0) - I - 1 >= 0
    //
    // Solving with the quadratic formula gives:
    //   R(I) = (-0.5 + sqrt(0.5^2 - 4 * 0.5 * (L(0) - I - 1))) / 1
    //        = -0.5 + sqrt(0.25 - 2 * (L(0) - I - 1))
    //
    // Since we want the minimum N, we take the ceiling of this value. This
    // will work as long as I > L(0), otherwise, R(I) is trivially 0.
    //
    // At any step, the length of the previous step is L(R(I) - 1), and the
    // distance of the index into the current step is then D = I - L(R(I) - 1).
    // The index of the same letter in the previous step is then:
    //   I' = 2 * (R(I) - 1) - D.
    //
    // We can repeat these calculations until I' < L(0).
    //
    // I'm not sure why I needed a -1 here, lol
    iprime := i + password_start - 1
    for iprime >= l0 {
      ac4 := 2 * (l0 - iprime - 1)
      r := -0.5 + math.sqrt_f64(0.25 - f64(ac4))
      n := i64(math.ceil(r))
      lprev := l0 + (n * (n - 1)) / 2
      d := iprime - lprev
      iprime = 2 * (n - 1) - d
    }
    password[i] = seed[iprime]
  }

  fmt.println(string(password))
}
