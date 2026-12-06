# Omarchy ExprTk Calculator

A compact, theme-aware floating calculator window for Omarchy. Expressions are parsed
and evaluated by a native [ExprTk](https://www.partow.net/programming/exprtk/)
helper, then copied to the Wayland clipboard when Enter is pressed.

## Features

- Live evaluation with adaptive 15-digit output
- ExprTk arithmetic, functions, constants (`pi` and `e`), and comparisons
- Radian trigonometry
- Postfix percentages (`10% * 1`) and native modulo (`10 % 2`)
- Automatic, cached compilation of the evaluator
- Omarchy theme colors and a movable, resizable window
- Expression and result retained while hidden during the shell session

Invalid, incomplete, and non-finite results are hidden. Assignments, local
variables, control structures, strings, vectors, and implicit multiplication
are not accepted.

## Install

```bash
omarchy plugin add https://github.com/nicolasdorier/omarchy-exprtk-calculator.git --enable
```

The evaluator compiles into `${XDG_CACHE_HOME:-~/.cache}` the first time the
window opens. A C++17 compiler, `sha256sum`, and `flock` must be available.

Add these bindings to `~/.config/hypr/bindings.lua`:

```lua
o.rebind("SUPER + SHIFT + Q", "Calculator", "omarchy-shell shell toggle nicolasdorier.exprtk-calculator")

hl.unbind("XF86Calculator")
o.bind("XF86Calculator", "Calculator", "omarchy-shell shell toggle nicolasdorier.exprtk-calculator")

-- FloatingWindow is a regular application window; float it in Hyprland.
o.window({ title = "^ExprTk Calculator$" }, { float = true, center = true })
```

Then validate Hyprland:

```bash
hyprctl reload
hyprctl configerrors
```

## Usage

- `Super+Shift+Q` (or `XF86Calculator`): show/hide, preserving the expression and result
- `Enter`: copy the current result, clear the calculation, and hide the window; invalid expressions stay open
- `Escape`: hide without clearing
- Window-manager close (`Super+W`): hide and clear the expression and result
- Clicking elsewhere leaves the window open
- Use the window manager's move/resize controls (Super + left/right drag)

State is kept in memory, not across shell restarts or plugin reloads.

Multiplication must be explicit: use `2 * pi`, not `2pi`. A postfix `%` means
divide the preceding value by 100 when no right-hand value follows. A `%` with
a right-hand value remains ExprTk modulo. Use `mod(10, -2)` for an otherwise
ambiguous signed divisor.

## Test

```bash
./tests/evaluator-test.sh
bash ./tests/lifecycle-test.sh
omarchy plugin validate .
```

## License

MIT. The vendored ExprTk header is also MIT licensed and pinned to commit
`1e4a80b5ec9b4832ed59c6faa65f625a01b18ef0`.
