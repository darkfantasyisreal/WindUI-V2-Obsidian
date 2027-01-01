## Unreleased

- Moved the drag sensitivity values into inset handles that stretch along the rail and stay inside both ends.
- Removed decorative outlines and darkened Obsidian. Search, text fields and chat still indicate focus.
- Kept glass opacity stable when stretching a handle reallocates its texture. Both showcase videos now demonstrate the sensitivity controls.
- Extended glass across the full window. The heading, sidebar and content share one optical layer with independent control tinting.
- Made slider handles elongated at rest. Dragging changes their width and steers the reflection. Grabbing the edge preserves the value.
- Added a centered opening zoom, animated sidebar resizing, directional page movement, selection travel and icon press feedback.
- Added a frame-based showcase renderer and a silent 1080p camera sequence.
- Added [V2 Sliders](examples/V2Sliders.luau) to the showcase. The tab demonstrates the default, full-width and tooltip layouts alongside the original sensitivity and thickness options.
- Fixed the full-width rail's parent sizing, reduced collisions between the value and title on narrow screens and kept edits from resetting the drag position. Tooltips now hide the side editor by default. Set `IsLabel = true` to show both.

# 2.1.0-obsidian.3

- Removed the second outline around the content pane. The toolbar now aligns with the sidebar controls. Both sides share one window surface and a full-height divider.
- Replaced the pale capsule on standard sliders with a round graphite handle in Obsidian. Holding the handle stretches it horizontally and activates refraction. Releasing it restores the opaque center.
- Added a landscape gesture check and preview for the Refraction slider.

# 2.1.0-obsidian.2

- Replaced the masked slider track with separate rounded rail and fill frames. The handle and fill share a single position during input and programmatic changes. Obsidian uses graphite and silver.
- Added a pressure response to the segmented selector, slider and effort slider. Holding a segment reveals an optical surface. Dragging stretches it toward the pointer. Release and focus loss restore the inset and scrolling.
- Added an optional native backdrop blur, reduced motion behavior and checks for clients without the effect. Updated the color picker to tint the new track.
- Added a [preview of the held selector](docs/previews/hold390.png) and a recording mode for touch gestures.

# 2.1.0-obsidian.1

- Added the Obsidian theme, macOS-style window controls, a fixed toolbar with search and a short-screen layout. Existing named themes remain available.
- Added a refracting navigation surface, a draggable material sample and a procedural background. The showcase alone owns the desktop wallpaper.
- Added IOR, signed curvature, roughness, blur radius and edge controls. Isolated the texture sampling buffers between cooperative renders.
- Fixed stale tab presses, missing flag reads, clipped settings, empty searches and resize gestures interrupted by focus loss.
- Extended the Lune adapter and rendering tools to cover the whole window and record a lens moving over the sample.

# 2.1.0-matrix.3

- Routed the effort and numeric controls through the native WindUI V2 Slider and its original BarHolder. Preserved the editable value, keyboard shortcuts, flags, callbacks and labelled stops.
- Moved the optical pass above the native Slider and Switch backing. The capsule lens responds to pressure, with a directional reflection and spring release.
- Added a grouped glass demonstration and gesture tests. Focus loss releases a captured slider or switch and restores the previous scrolling state.
- Corrected a Keybind enum that interrupted keyboard navigation.

# 2.1.0-matrix.2

- Modified the V2 Window, Tab, Element and Creator paths directly. Removed the separate preview window and alternate entry point.
- Added LiquidGlass and HighContrast to the original theme registry. Updated navigation, title reveal, resizing, compact spacing, input focus and transitions.
- Extended the V2 refraction kernel with cooperative work, frost sampling and edge reflections. Shared the motion scheduler with Creator custom tweens.
- Added effort, segmented and radio modes to Slider and validated, multiline and masked fields to Input. Registered new elements through V2 discovery.
- Added a conversation tab with paged history, streaming, retry and local composer actions.
- Fixed slider bounds, label destruction, checkbox callbacks, font assignment and cleanup of window resources.
- Updated Studio assets, examples, compatibility checks and documentation. Read the test limits before release.

# 2.0.2

## Patch #2

- feat: `SubIcon` for `Title` template (island activity)
- feat: elements automatically wrap their right side
- feat: `StrokeColor` to `Activity` (island)
- feat: `:Destroy()` to all elements
- feat: `User` in settings
- fix: `ZIndex` overflow in ui components (#2 | orialdev)
- fix: Slider bar `ZIndex` (#1 | orialdev)
- fix: `User` username & name width
- fix: `Group` element shape
