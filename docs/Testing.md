# Verification and remaining risks

## Automated checks

The release was built from the modified Footagesus V2 checkout at b9e6f61 using Rojo, Lune and the repository's Wax bundler.

- `lune run tests/Artifacts` compiled 123 place scripts plus the single-file bundle. It compared 109 non-vendored source files to both the importable model and the place. It checked that the root uses the V2 Window module and has no separate matrix child.
- `lune run tests/Headless` loaded the model root through a client adapter. All eight viewport inputs passed. Sizes were 1920×1080, 1366×768, 1024×600, 932×430, 844×390, 667×375, 390×760 and 320×540.
- Checks cover native tab identity, size limits, the existing Input and Slider setters, max bounds, flag changes, Unicode truncation, switch and checkbox values, tab removal, chat selection, 400 history records with incremental rendering, close and reopen, themes and disposal. The tests also exercise the window buttons, tab search with Return, the compact menu, settings bounds, the movable sample and geometry changes with IOR and curvature. The suite checks motion queues, active lenses and its simulated delay queue after teardown.
- `lune run tests/Headless full editable blur` also completed all eight sizes with mock EditableImage and UIBlur objects. Checks cover fill alignment at both ends, thumb lift, a held segmented selection, directional stretch, release and focus interruption. The phone case also checks disabled input, mouse dragging and reduced motion. Both runs simulate a touch slider drag, arrow adjustment, numeric edit, switch tap, drag and focus interruption. The checks inspect the stock BarHolder and the order of the optical pass, using explicit test bounds for AutomaticSize. A separate forced allocation failure produces a deliberate warning, then the test verifies recovery.
- The simulated [desktop](previews/workspace1366.png), [phone](previews/workspace320.png) and [chat](previews/chat390.png) views use the whole window tree. The preview renderer approximates native nine-slice silhouettes and uses pixels produced by the Luau refraction kernel for the optical layer.

The [landscape preview](previews/workspace844.png) and [held slider](previews/slider844.png) show the same value at 844×390. Tests check the shared toolbar alignment, divider height, absence of decorative rims around the window and panel, opaque resting handle, active optical pass on hold, and cleanup after focus loss. Run `lune run tests/Headless landscape editable blur` and `node tools/preview.cjs --landscape` to reproduce the pair.

The [V2 slider comparison](previews/sliders390.png) runs at 320×540, 390×760 and 1366×768. Tests exercise editing the side value, dragging to the end of the full-width rail, showing and hiding the tooltip, comparing sensitivity, restoring scrolling and freeing the optical layers. The [drag comparison](previews/drag390.png) also checks the gap around each handle at minimum, midpoint, maximum and during a drag. A separate case verifies that setting a custom handle size and tooltip together still works. The adapter supplies layout bounds and approximates the tooltip pointer.

In 360 recorded frames of the three sensitivity controls across phone and desktop, the minimum observed clearance was 3 px for Auto and Direct and 2 px for the compact rail. The value stayed visible throughout each gesture. These measurements use the control geometry captured by Lune.

## Installed demo and HD preview

The harness tests the installed KawaiiLua script with simulated HttpGet and authenticated syn.request responses containing the built bundle. It verifies the remote URLs and headers. The script starts on Workspace. Tests use 606 × 338, 844 × 390, 390 × 760, 320 × 540 and 1366 × 768. They cover individual corner masks, touch focus, fixed topbar switching, selection of each material, lens resolution, settings bounds and cleanup. The generated zoom film uses whole frames from this run. It is an offline layout preview. In-game fonts, device scaling, frame times and platform blur still require a Roblox client.

Rebuild the material sheets and offline HTML using Node 26, the existing Desktop.png and the development dependencies. The canvas test exercises the embedded code with simulated DOM events. It compares each embedded PNG with its file and checks 24 distinct outputs across two sizes and four materials.

~~~sh
npm run glass
node tests/GlassWeb.cjs
~~~

Copy the current PNGs and rebuilt bundle to KawaiiLua before the installed run. The web capture includes the sidebar opening and closing at 60 scheduler steps per second, the pressed switch and the text fields. The test checks touch, keyboard, interrupted animations, reduced motion and typing with Vietnamese accents. It also checks that dragging on the local sprite path avoids per-pixel Luau renders.

~~~sh
lune run tests/Headless polish sprites none web
node tests/MenuLayout.cjs
lune run tests/Headless installed editable blur web layout
node tests/MenuLayout.cjs --verify
SCENE_DIR=tests/out/web/ node tools/preview.cjs
node tests/WindowPreview.cjs
node tools/sidebar-preview.cjs
SCENE_DIR=tests/out/web/ node tools/installed-preview.cjs
sh tools/compact-film.sh
~~~

The first run simulates local assets without EditableImage. MenuLayout measures the Language and Theme fields in all five layouts because the mock lacks a native UIListLayout solver. The second run feeds the measured rectangles to Luau and checks the installed menu bounds, selection, dismissal, window actions and restoration. Tests fire Activated signals. Device touch routing and display performance still require testing in the client.

## Optical kernel

Median elapsed time for 12 repeated renders of a moving layer in the Lune test environment, rounded to 0.1 ms. The test renders one solid layer under a lens with blur, dispersion and reflection enabled.

| Output | Median | Maximum |
|---|---:|---:|
| 56×24 | 33.9 ms | 36.0 ms |
| 112×48 | 44.1 ms | 48.3 ms |
| 168×72 | 100.6 ms | 324.0 ms |

Large lenses can take multiple frames. These are synchronous kernel timings from the editable suite on the Termux host with other tests running and no engine texture upload. The live renderer distributes work over scheduler ticks and can lower quality. No device FPS or memory claim follows from these numbers.

## Reproducing the previews

Install the project dev dependencies and provide Rojo, Lune and FFmpeg with libx264. Run `npm run preview` for stills or `npm run showcase:film` for the silent videos.

- `tests/out/showcase/WindUI-Showcase.mp4` contains a 1920 × 1080 camera sequence at 60 fps. The touch sequences use 30 samples per second. The title, framing, camera moves and scene transitions are presentation effects.
- `tests/out/v2/sliders.mp4` shows all six controls on a 390 × 760 viewport at double resolution. The sensitivity comparison starts at six seconds. Each recorded frame checks the opacity of the active inset lens.
- `node tools/showcase.cjs --proof` exports selected camera positions after capture. The renderer reads the serialized Luau control trees and their optical textures. It composites moving controls independently from the static window.
- The V2 test checks an off-center press, stretching beyond resting and held widths, a short rail with automatic sensitivity, and release. Window checks cover centered intro cancellation, interrupted sidebar motion, page changes, high contrast and reduced motion.

To render the separate silent motion study, run the following commands from the same directory.

```sh
lune run tests/Headless motion editable
node tools/preview.cjs --motion
ffmpeg -framerate 30 -i tests/out/motion/frame%03d.png -frames:v 120 -an -pix_fmt yuv420p -c:v libx264 -crf 15 -preset fast -movflags +faststart tests/out/glass.mp4
```

To reproduce the V2 examples and sensitivity comparison, run the following commands. Omit the motion argument and the last command for stills only.

```sh
lune run tests/Headless v2 editable blur motion
node tools/preview.cjs --v2
node tools/showcase.cjs --phone
```

For the three-way selector and slider, record and render the touch sequence separately.

```sh
lune run tests/Headless controls editable blur
node tools/preview.cjs --controls
ffmpeg -framerate 30 -i tests/out/controls/frame%03d.png -frames:v 120 -an -pix_fmt yuv420p -c:v libx264 -crf 15 -preset veryfast -movflags +faststart tests/out/controls.mp4
```

The controls recording advances two simulated heartbeats per frame. It shows the Luau optics and the changing geometry. Native UIBlur is checked through property changes only. The adapter moves the glass sample using touch events. Each recorded frame waits for the Luau optical pass to settle at Balanced quality. Playback timing is illustrative and does not measure live frame rate.

## Studio validation still required

This environment did not provide Roblox Studio. Lune simulates signals, timing, properties, inputs and TweenService. The preview includes the main window, sidebar and toolbar. It approximates layout and fonts and omits the Island, beta shadow effects and lower drag handle. Real device input, typography, GPU upload, layer ordering, Island restoration, all modal interactions, memory retention and full visual parity remain unverified.

Open dist/MatrixShowcase.rbxl in Studio and press Play. On the client run `require(game.ReplicatedStorage.MatrixChecks)()`. Exercise the bottom handle and Island, resize and interrupt the intro, check arrow keys and touch drags, switch themes, open selectors and dialogs, send /error and retry in Chat. Check keyboard occlusion and safe areas on small phones. Profile allocations and frame time with each quality level, then destroy the window. Use a published test place with the required image permissions to check optical sampling separately from the fallback.
