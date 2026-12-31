# Design A

![Mist](tile.svg) ![Ink](tile-dark.svg)

Edit [glyph-mono.svg](glyph-mono.svg) on its 108-unit grid. Keep the element IDs and explicit absolute path commands. The belly, flukes and back meet at the two tail tips. The sprout, two droplets and eye move independently.

Run the generator from the repository root after editing the master. The second command verifies the generated files without writing them.

```sh
python3 src/flutter/tool/make_brand_mark.py
python3 src/flutter/tool/make_brand_mark.py --check
```

GitHub uses the white tile. The default Android icon uses the white tile in light mode and the ink tile in night mode. The explicit colour choices stay fixed. Android adaptive icons and their Flutter previews scale the artwork to 70% and place its optical centre (53.50, 51.20) at (54, 54). All strokes fit inside the 66-unit safe circle. The 24dp notification icon uses its own transparent viewport. Flutter draws the same curves directly for the splash, new chat and activity indicator.
