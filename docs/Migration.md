# Migrating from WindUI V2

Keep the same module name, require statement, `WindUI:Window`, `window:Tab` and `window:Open()` sequence. Existing `Switch.OnSwitch`, `Checkbox.OnCheckbox`, `Input.OnChange`, slider flags, nested groups and the Island use the same entry. The new features work through the V2 element registry.

## Changes to check

- The default theme is Obsidian. For the mint palette use `WindUI:SetTheme("LiquidGlass")` before creating windows. The theme registry remains global.
- ScreenGui uses the safe area and defaults to PlayerGui in Studio. Absolute coordinates can differ. Small screens can constrain the window below its requested minimum.
- The toolbar belongs to the window. The gear opens settings and the red control destroys the window. The first tab is selected automatically and a subsequent explicit `Selected = true` takes precedence. Tabs are keyed by their original GUID. Store the tab returned from the factory.
- Use `Intro = false` to skip the opening sequence and `IsRefraction = false` to disable the material. A supported EditableImage path is required for sampled lenses.
- Plain Input still commits on focus loss. Advanced input options enable live changes. Password masking is presentation only. Avoid persisting sensitive text in flags.
- Slider.LineFrame now uses a Frame with UICorner. For direct styling, change LineFrame.ImageColor3 to LineFrame.BackgroundColor3. The public AccentColor, BarColor and SecondaryColor options keep their existing meaning.
- Registered flags now update synchronously. Early writes still wait for registration. Slider:SetMax updates the correct bound.

## Replacing the earlier preview

Remove the alternate module require and any Matrix option. Use the root WindUI module. Size is a Vector2. Call `window:Open()` after constructing the tabs. Use `WindUI:Notification`, `window:Dialog(options):Open()` and native V2 `Colorpicker`. The demonstration shows how to switch to named themes.

## Applying the source patch

The download includes `WindUI-V2-source.patch` for the upstream commit b9e6f61. From a clean checkout run `git apply --check WindUI-V2-source.patch`, then `git apply WindUI-V2-source.patch`. It covers src only. Use the full ZIP for the showcase, tests, documentation and generated artifacts. Do not apply the patch again to the modified sources in the archive.
