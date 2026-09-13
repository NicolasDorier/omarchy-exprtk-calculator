# Omarchy ExprTk Calculator

A compact, theme-aware calculator overlay for Omarchy. Expressions are parsed
and evaluated by a native [ExprTk](https://www.partow.net/programming/exprtk/)
helper, then copied to the Wayland clipboard when Enter is pressed.

## Features

- Live evaluation with adaptive 15-digit output
- ExprTk arithmetic, functions, constants (`pi` and `e`), and comparisons
- Radian trigonometry
- Postfix percentages (`10% * 1`) and native modulo (`10 % 2`)
- Automatic, cached compilation of the evaluator
- Omarchy theme colors and overlay behavior

Invalid, incomplete, and non-finite results are hidden. Assignments, local
variables, control structures, strings, vectors, and implicit multiplication
are not accepted.

## Install

```bash
omarchy plugin add https://github.com/nicolasdorier/omarchy-exprtk-calculator.git --enable
```

The evaluator compiles into `${XDG_CACHE_HOME:-~/.cache}` the first time the
overlay opens. A C++17 compiler, `sha256sum`, and `flock` must be available.

Add these bindings to `~/.config/hypr/bindings.lua`:

```lua
hl.unbind("SUPER + CTRL + Q")
o.bind("SUPER + CTRL + Q", "Calculator", "omarchy-shell shell toggle nicolasdorier.exprtk-calculator")

hl.unbind("XF86Calculator")
o.bind("XF86Calculator", "Calculator", "omarchy-shell shell toggle nicolasdorier.exprtk-calculator")
```

Then validate Hyprland:

```bash
hyprctl reload
hyprctl configerrors
```

## Usage

- `Enter`: copy the current result and close
- `Escape`: close without copying
- Click outside the card: close without copying

Multiplication must be explicit: use `2 * pi`, not `2pi`. A postfix `%` means
divide the preceding value by 100 when no right-hand value follows. A `%` with
a right-hand value remains ExprTk modulo. Use `mod(10, -2)` for an otherwise
ambiguous signed divisor.

## Test

```bash
./tests/evaluator-test.sh
omarchy plugin validate .
```

## License

MIT. The vendored ExprTk header is also MIT licensed and pinned to commit
`1e4a80b5ec9b4832ed59c6faa65f625a01b18ef0`.
