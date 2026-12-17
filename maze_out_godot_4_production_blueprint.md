# Maze Out! — Godot 4 Production Blueprint

With the deadline set for **17:00 Friday, Dec 18, 2026**, you have roughly 45 hours—more than enough time to ship a crisp, rock-solid build if you lock down the architecture right now and avoid scope creep.

Below is the complete production blueprint to build **Maze Out!** in Godot 4, engineered specifically to hit every grading criterion cleanly.

## 1. Lock Down the Core Rules & Scope

*Maze Out!* (Arrow Jam) is a timed arrow-escape puzzle. Before writing code, make sure your ruleset is 100% faithful to the core loop:

* **Board & Arrows:** A 2D grid populated with straight or bent (winding) arrows, each occupying a contiguous chain of grid cells with a directional head.

* **Movement Rule:** When tapped, trace a straight line from the arrow's **head** in the direction it points to the edge of the board. The shape of the arrow's body never blocks its own exit—its body simply follows the head out.

* **Clear Path:** If no other arrow occupies any cell along that straight line, the arrow immediately frees its grid cells and slides off the board.

* **Blocked Path (Miss):** If another arrow sits anywhere on that line, the tapped arrow bumps forward into the blocker, flashes red (along with the blocker), snaps back to its spot, and costs **1 Heart/Life**.

* **Win Condition:** All arrows are cleared from the board before the timer hits zero.

* **Lose Condition:** Either the **countdown timer reaches 0:00** (the signature tension of *Maze Out!*) OR the player **loses all 3 hearts** from blocked taps. Including both makes the lose state unmistakable and easy for graders to verify.

* **UI Controls:** Level indicator, countdown timer, hearts display, an always-accessible **Restart** button, and Win/Lose overlays with **Retry** / **Next Level**.

## 2. Critical Godot 4 Setup Decisions (Avoid Export Traps)

Make these three decisions right now so you do not get stuck 2 hours before submission:

1. **Use GDScript, Not C#:** Even if you are comfortable with C#, **Godot 4's .NET/C# runtime does not support Web (HTML5) exports**. Using GDScript lets you export a playable Web build (e.g., hosted on **itch.io**) in 2 minutes, which is far faster for graders to test than sideloading an APK.

2. **Renderer & Viewport:**

   * Choose **Compatibility** renderer (WebGL2) so Web exports run smoothly on any browser without shader glitches.

   * Set Window Viewport to **540 × 960** (portrait mobile ratio), Stretch Mode to **`canvas_items`**, and Aspect to **`keep`**.

3. **Web Export Threading:** In Godot 4.3+, disable **Thread Support** in the Web export preset (single-threaded export). This avoids `SharedArrayBuffer` / COOP-COEP header errors on static hosts and guarantees your game boots on the first click.

## 3. Data-Driven Level Architecture (Zero Code Changes for Level 6)

The assignment explicitly requires level data to be separated so adding Level 6 requires **zero code changes**. Store your levels in **JSON** rather than hardcoding scenes—graders browsing your public GitHub repo can immediately open a JSON file and verify your data-driven design.

### Folder Structure

```
res://
├── data/
│   ├── levels_manifest.json   # Ordered list of level files
│   ├── level_01.json
│   ├── level_02.json
│   ├── level_03.json
│   ├── level_04.json
│   └── level_05.json
├── scenes/
│   ├── Main.tscn              # Game loop, Timer, Lives, UI state
│   ├── Board.tscn             # Grid math, occupancy map, input
│   ├── Arrow.tscn             # Visual (Line2D + Head Polygon) & Tweens
│   └── HUD.tscn               # Timer, Hearts, Restart, Win/Lose panels
└── scripts/
    ├── LevelLoader.gd         # Reads manifest + parses JSON
    └── LevelValidator.gd      # Optional solver to guarantee solvability

```

### Why `levels_manifest.json`?

In Godot Web exports, scanning folders with `DirAccess` can fail or return `.remap` files. Using a simple manifest file avoids that completely:

```
{
  "levels": [
    "res://data/level_01.json",
    "res://data/level_02.json",
    "res://data/level_03.json",
    "res://data/level_04.json",
    "res://data/level_05.json"
  ]
}

```

To add Level 6, you just drop `level_06.json` into `res://data/` and append one line to `levels_manifest.json`—zero GDScript edits.

### Level JSON Schema

Represent each arrow as an ordered array of grid coordinates `[tail, ..., head]`. **Pro tip:** Do *not* store a separate `direction` string if an arrow has 2+ cells—derive the direction directly from `head - neck` (`cells[-1] - cells[-2]`). This makes invalid/contradictory level data impossible.

```
{
  "level_id": 1,
  "name": "First Steps",
  "grid_width": 5,
  "grid_height": 5,
  "time_limit": 45,
  "max_lives": 3,
  "arrows": [
    {
      "id": "a1",
      "color": "#4ECDC4",
      "cells": [[1, 2], [2, 2], [3, 2]]
    },
    {
      "id": "a2",
      "color": "#FF6B6B",
      "cells": [[2, 4], [2, 3], [1, 3], [1, 1]]
    }
  ]
}

```

*(For single-cell arrows if you ever use them, allow an optional `"dir": [1, 0]` fallback.)*

## 4. Step-by-Step Implementation Guide

### Step 1: Grid Occupancy & Raycast Logic (`Board.gd`)

Keep all game rules in pure grid coordinates (`Vector2i`), completely decoupled from pixel visuals.

* Maintain a single dictionary: `var grid_map: Dictionary = {}` mapping `Vector2i -> ArrowNode`.

* When a level loads, register every arrow's `cells` into `grid_map`.

* **Path Check Function:**

```
# Returns the first blocking ArrowNode, or null if the path to the edge is clear
func get_blocker(arrow: ArrowNode) -> ArrowNode:
	var cursor: Vector2i = arrow.head_cell + arrow.direction
	while cursor.x >= 0 and cursor.x < grid_width and cursor.y >= 0 and cursor.y < grid_height:
		if grid_map.has(cursor) and grid_map[cursor] != arrow:
			return grid_map[cursor]
		cursor += arrow.direction
	return null

```

* **Snappy Input (Key Game Feel Secret):** When `get_blocker(arrow) == null`, **immediately erase the arrow's cells from `grid_map`** before starting its slide-out animation. This lets fast players tap the next unlocked arrow without waiting 0.3 seconds for the previous animation to finish.

### Step 2: Rendering Bent Arrows Cleanly (`Arrow.tscn`)

You do not need art assets. Godot's built-in **`Line2D`** + **`Polygon2D`** gives you crisp, scalable vector arrows of any shape:

1. Convert each `Vector2i` in `arrow.cells` to local pixel center positions (`Vector2(cell) * cell_size + Vector2(cell_size * 0.5, cell_size * 0.5)`).

2. Feed those points into a `Line2D` with `joint_mode = LINE_JOINT_ROUND`, `begin_cap_mode = LINE_CAP_ROUND`, and `width = cell_size * 0.38`.

3. Place a small triangle `Polygon2D` at the `head` point, rotated to `Vector2(arrow.direction).angle()`.

4. **Hit Detection (Don't use physics colliders):** Instead of fiddling with `Area2D` shapes on bent lines, handle clicks directly in `Board.gd` by converting the mouse/touch position to a grid cell:

```
var cell := Vector2i(floor(local_pos.x / cell_size), floor(local_pos.y / cell_size))
if grid_map.has(cell):
	_on_arrow_tapped(grid_map[cell])

```

This is 100% accurate, zero-overhead, and guarantees players never misclick a bent arrow.

### Step 3: Juice & Visual Feedback (30 Minutes, Huge Impact)

Even with simple colored blocks, clean feedback makes the game feel like a real product:

* **Slide-Out Animation:** For a straight arrow, tween its `position` along `direction * exit_distance`. For a **bent arrow**, animate it like a snake following its own path: each frame (or via a short `Tween` method), advance the head forward along `direction`, shift points along the polyline, and trim from the tail until the whole `Line2D` exits the board.

* **Blocked Bump:** Tween the arrow `10px` in `direction` over `0.06s`, then back to `0` over `0.08s`. Simultaneously modulate both the tapped arrow and the `blocker` arrow to red (`Color.INDIAN_RED`) for `0.15s`.

* **Auto-Centering Board:** Dynamically calculate `cell_size = min(board_area.x / grid_width, board_area.y / grid_height)` so a 4×4 level and an 8×8 level both fit neatly inside the viewport without ever needing camera zoom.

### Step 4: Designing 5 Escalating Levels (+ Solvability Check)

Because removing any free arrow only opens space, an arrow puzzle can never put the player into a dead end **as long as the initial layout has no deadlock cycle** (e.g., Arrow A blocks B, and B blocks A).

**Write a 20-line Solver (`LevelValidator.gd`)** that runs on startup in debug mode:

```
# Simulates greedily removing free arrows; returns number of "waves" (or -1 if unsolvable)
static func validate_level(level_data: Dictionary) -> int:
	var remaining: Array = level_data["arrows"].duplicate(true)
	var waves := 0
	while remaining.size() > 0:
		var free_indices: Array[int] = []
		for i in remaining.size():
			if _is_free(remaining[i], remaining, level_data["grid_width"], level_data["grid_height"]):
				free_indices.append(i)
		if free_indices.is_empty():
			return -1 # Deadlock cycle detected!
		# Remove all free arrows in this wave (reverse order)
		free_indices.reverse()
		for idx in free_indices:
			remaining.remove_at(idx)
		waves += 1
	return waves

```

That `waves` number is an **objective difficulty metric** (dependency depth). Aim for this progression across your 5 levels:

| Level | Grid Size | Arrows | Target Waves | Timer | Design Focus | 
| ----- | ----- | ----- | ----- | ----- | ----- | 
| **1** | 4×4 | 4–5 | 2 waves | 45s | Straight arrows only; teaches clear path vs. blocked path. | 
| **2** | 5×5 | 7–8 | 3 waves | 45s | Introduces L-shaped bent arrows; teaches that the body doesn't matter. | 
| **3** | 6×6 | 11–13 | 4–5 waves | 50s | Interlocking bent arrows; forces clearing edges inward. | 
| **4** | 7×7 | 15–17 | 6–7 waves | 55s | Bottleneck design: only 1–2 arrows are free at the start to unlock the chain. | 
| **5** | 8×8 | 20–24 | 8–10 waves | 60s | Dense winding maze with U-bends and tight time pressure. | 

*(Mentioning your automated `LevelValidator` and wave-depth metric in your 1-page README will stand out strongly to technical reviewers.)*

## 5. 45-Hour Execution Schedule

* **Tonight (Wednesday, 2–3 hrs):** Set up Godot 4 project, `LevelLoader.gd`, `Board.gd` grid occupancy + click-to-cell + `get_blocker()`, and render basic `Line2D` arrows on Level 1.

* **Thursday Morning/Afternoon (4–5 hrs):** Implement snake-follow slide-out animation, blocked bump/red flash, Timer, 3 Hearts, Win/Lose/Restart HUD, and `LevelValidator.gd`.

* **Thursday Evening (3 hrs):** Author Levels 1–5 in JSON, verify every level passes `LevelValidator` with increasing wave counts, and playtest timers so they feel tense but fair.

* **Friday Morning (2–3 hrs):** Export to **Web (HTML5)**, upload to **itch.io** (set to public/unlisted link accessible to anyone), verify it runs smoothly in an incognito browser, and push clean public repo to **GitHub**.

* **Friday Afternoon (Before 15:00 — leave a 2-hour buffer!):** Write the **1-page README** answering all 4 required questions, finalize your **AI usage log**, optionally record a 1-minute gameplay clip, double-check all link permissions ("Anyone with the link can view"), and submit before 17:00.

## Reference

* [Maze Out! - Tap Puzzle iOS Gameplay (YouTube)](https://www.youtube.com/watch?v=6tObwJPw-JA)