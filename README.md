# Lantern Rota

A small, real-time 2D watch-rotation RTS for Godot 4.6.3. Keep at least one wall segment standing through two nights. Each unheld gate attack costs one segment. There are ten gate attacks across both nights.

## Play

- Select **Ash / Reed / Flint** with **Q / W / E** or click a crew card.
- Order the selected crew to **West / East / Camp** with **A / D / S** or click a location.
- **Space** starts or pauses the clock. You can issue new orders while paused. **R** resets. The same options are clickable.
- A crew takes **1.1 seconds** to reach a post and does not defend in transit. Several crews can hold the same gate. Watch power adds together at that gate.
- Standing watch at night drains **5 stamina/sec**; resting at camp restores **15/sec**. Tired and shaken crews contribute less power per point of stamina. The cards show stamina, power and morale.
- Each night has four waves, at **4, 8, 12, 16** seconds. The wave strip shows required power by gate (W/E); the final wave reaches both gates. Night 2 mirrors Night 1.

Hint: After the first wave, rest its defender. The second defender can rest after wave two. Send the fresh reserve to meet wave three, then send your rested first defender to the other gate for the final wave.

## Run and test

Import `project.godot` in Godot 4.6.3 and press F6 on `main.tscn` or F5 for the project. For the Web ZIP, extract the whole folder, run a local HTTP server there (e.g. `python -m http.server 8000`), and open `http://localhost:8000`. For Linux x86-64, extract the ZIP, make the executable executable if needed, and launch it.

With matching 4.6.3 export templates installed, the Web and Linux export presets are available in the editor. To run the deterministic smoke test:

```sh
godot --headless --path . --script res://tools/smoke.gd
```

Original game code, map and procedural drawings. Only standard export setup and engine notices were carried over from Floodline Works. No third-party media or add-ons. See GODOT_NOTICES.txt for the engine's notices.
