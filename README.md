# Advent of Code, 2025 :christmas_tree:
My solutions to the [Advent of Code 2026] in [odin].

I like to use the Advent of Code as a learning opportunity. This year, I
decided on learning [odin]. I have zero experience with the language.

## Retrospective :santa:
This was the first year I really fell behind on the AoC puzzles. In past years,
there have been one or two puzzles that I needed to finish up the next day, but
I'm just wrapping up now, 4 days late, this year... I'm much busier than
previous years :sob: But, fun busy... so, I guess I shouldn't complain.

I liked odin. It's a pretty solid language with some nice features. Though,
even by the end, I found myself scratching my head at some error messages. Odin
abstracts away memory management and pointers from you, but has just enough of
manual management that it isn't always clear when you need to explicitly free
something, or when you aren't allowed to use the address operator. For example,
a type can be a pointer type (`^T`), but still require the address operator to
pass it to a function that requires a pointer type. My old brain can't stop
thinking that'll make it a double-pointer.

But, I do enjoy some of the syntax niceties, such as the `or_*` operators,
ranges, multiple return values, etc. The standard libarry is quite extensive,
too, and `defer` is really nice. Overall, I was pleased with odin. I'd like to
write more with it.

## Notable Algorithms and Data Structures :snowflake:
* Matrices - [day 6], part 2, I used some matrix math to calculate coordinates
  without actually rotating or flipping my grid. [odin]'s built-in support for
  matrices, in addition to swizzling, made this really nice.
* Gaussian Elimination - [day 7], part2. My implementation is fairly
  rudimentary, and actually fails to solve some times. It's non-deterministic
  because it iterates through the keys of a map (actually, two maps), and odin
  doesn't guarantee any order for maps. But, it _does_ work if you run it
  enough times, and I didn't have the time to figure out how to fix the times
  it doesn't work.
* A* - [day 10], part 1, used an A* search to find the shortest path through a
  grid. Part 2 used the same A* algo with some different heuristics.

:snowman_with_snow:

[Advent of Code 2026]: https://adventofcode.com/2026
[odin]: https://odin-lang.org/
[day 6]: https://github.com/bmatcuk/adventofcode2026/blob/main/day06/part2/part2.odin
[day 7]: https://github.com/bmatcuk/adventofcode2026/blob/main/day07/part2/part2.odin
[day 10]: https://github.com/bmatcuk/adventofcode2026/blob/main/day10/part1/part1.odin
