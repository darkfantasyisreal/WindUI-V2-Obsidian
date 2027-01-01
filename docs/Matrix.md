# WindUI V2 API additions

## Window and navigation

Use the root module from a Roblox client. [Showcase.luau](../examples/Showcase.luau) contains the running example. All new controls run through the same Tab constructor and an element with a Flag is registered in `window.AllElementsWithFlag`.

- `WindUI:Window({Title, Icon, Desc, Author, Size, MinSize, MaxSize, SidebarWidth, Search, Compact, Theme, Intro, ReducedMotion, Glass, GlassLayers, BackgroundImage})` accepts Vector2 sizes. Call `Open()`, `Close()`, `Minimize()`, `Restore()`, `Maximize(boolean?)`, `Resize(Vector2)` and `Destroy()`. Use the titlebar controls or the original bottom handle. The red button calls Destroy, yellow minimizes to the Island and green toggles Maximize. Call `window:OpenSettings()` for the settings dialog. Drag the title to move the window. The subtitle uses Desc, then Description, then Author. The compact menu keeps Minimize and Close outside the scrolling tab list.
- `Collapse(boolean?)` toggles icon navigation. `FilterTabs(text)` matches titles literally. Give related tabs the same string `Group`. A tab offers `Select()`, `Destroy()`, `SetTitle()`, `SetIcon()` and `Tag()`.
- `SkipIntro()`, `ReplayIntro()` and `SetReducedMotion(boolean)` control the new transitions. The operating system preference is also consulted.
- `Popover({Anchor, Actions})` and `ContextMenu` accept a GuiObject anchor and actions with Title, Icon, Disabled, Selected and OnClick. Use `Dismiss()` to close. Dialog, AdvancedDialog, BottomButton and library notifications retain their V2 APIs.

## Fixed section tabs

Create one topbar per tab. Add controls to its pages with the standard tab methods. Controls created directly on the tab stay on the first page. The bar keeps a separate scroll position for each page.

~~~luau
local elements = window:Tab({ Title = "Elements", Icon = "lucide:blocks" })
local sections = elements:Topbar({ "Inputs", "Choices", "Actions" })
sections.Pages[1]:Textbox({ Title = "Display name" })
sections.Pages[2]:Checkbox({ Title = "Show labels" })
sections.Pages[3]:Button({ Title = "Settings", OnClick = function() window:OpenSettings() end })
sections:Select(1)
~~~

## V2 slider examples

The [WindUI V2 guide](https://obranchy.github.io/docs/windui-v2/slider/) shows three configurations of the same control. Open **Examples → V2 Sliders** in the showcase or use these calls in your own tab.

```luau
tab:Slider({ Title = "Volume", Value = 50 })
tab:Slider({ Title = "", FullWidth = true, Value = 64 })
tab:Slider({ Title = "Volume", Value = 40, IsTooltip = true, IsTooltipOnBottom = true })
```

The default slider has an editable number. FullWidth hides the title and the side value. IsTooltip displays the value while dragging. Add IsLabel = true to keep a separate editor with the tooltip. IsLabelOnBar puts the number inside the handle. The [sample](../examples/V2Sliders.luau) uses the guide's yellow accent and the active theme's handle and unfilled rail.

The second group follows the [upstream examples](../client/Example.client.luau#L1188-L1234). Once a drag starts, AutoSensitivity uses one step per pixel when the number of steps exceeds the available travel in pixels. Set AutoSensitivity = false for direct positioning. Thickness changes the height of the rail.

With `IsLabelOnBar = true`, the default rail is 26 px tall. Set `Thickness = 20` for the compact 16 px handle. It widens on hold and stays inside the track at both limits. Explicit rails below 18 px keep an overlaid handle. The comparison keeps the live value inside each handle to avoid covering nearby rows. Add `IsTooltip = true` to move the value into a floating tooltip during a drag.

## Form controls

`tab:Slider` accepts the original Min, Max, Value, Step and OnChange options. The effort and numeric variants share a rounded track. The LineFrame and its Fill child are Frames. Use SecondaryColor and AccentColor when creating the control. Code that directly tints LineFrame should now set BackgroundColor3. The original BarHolder defines the input range. Toggle delegates to the V2 Switch. Both controls mount the optical layer under Bar.Refraction.

Use Mode "Continuous" or NumericInput for the wide control. Step zero permits continuous motion. Arrow keys adjust the focused control, Shift increases precision for continuous values, and Home and End jump to bounds.

`EffortSlider`, `RadioGroup` and `SegmentedControl` delegate to Slider. Supply Labels, optional ShortLabels and Descriptions, and a one-based Value. `Set(indexOrLabel)` updates the value and calls `OnChange(index,label)`. The selection expands on hold and settles at the nearest option on release. OnCommit fires once on normal release. Losing focus keeps the last selection and releases scrolling without committing. `window.Flags.Depth = "High"` works for a slider registered under Depth.

`Dropdown` and `MultiSelect` accept Options, Selected, IsMulti and AllowNone. Call Open, Close, Refresh or Select on the returned element. Menus choose a side of the trigger with room for complete rows and scroll within the window when needed. Reduced motion skips the two stages of expansion shared with the compact sidebar.

`Input` supports Clearable, LeadingIcon, TrailingIcon, MaxLength, Counter, Password, Multiline, AutoResize, MaxHeight, Validate and OnSubmit. Validate returns an error string or nil. Plain V2 inputs commit on focus loss or Set and pass the Enter state to OnChange. Enhanced inputs update immediately and defer persistence until the user pauses or leaves the field. Textbox, TextArea and SearchBar are presets. `SetDisabled(boolean)` is available on controls using the shared Element wrapper.

Toggle wraps Switch. MultiSelect enables Dropdown.IsMulti. Section uses Label, Card uses Paragraph, IconButton uses Button and ProgressBar uses Progress. Avatar accepts Image or UserId. Badge uses Tag. LoadingIndicator supports `Set(boolean)`.

## Conversation tab

`window:Chatbox({Title, Messages, PageSize, MaxLength, Placeholder, Actions, OnSend, OnStop, OnCopy})` returns a V2 tab. Messages have Role (user, assistant or system), Text and optional Timestamp, Name and Avatar. Bold text, inline code and fenced code blocks are supported.

```luau
window:Chatbox({
    Actions = {{Title = "Attach context", OnClick = function(tab)
        tab:Attach("project.luau")
    end}},
    OnSend = function(text, files, done, tab)
        local id = tab:AddMessage({Role = "assistant", Text = "Received "})
        tab:Stream(id, tostring(#text) .. " bytes")
        done()
    end,
})
```

Call `done(errorMessage)` to offer Retry. Stop invokes OnStop, which should cancel the producer. Attachment strings are labels. The library has no chat transport. OnCopy receives plain text. The fallback opens a selectable field. Other methods include SetHistory, LoadEarlier, ScrollToEnd, SetStatus, ClearAttachments, Send, Retry and Stop. Try sending `/error` in the demo.

## Material and motion

Use `window:SetGlass({Quality = "Ultra", FrostIntensity = 0.35})` to patch live lenses. HD is the default. The demo exposes Performance, HD and Ultra. The older Balanced value remains supported. HD targets 1.5 samples per logical pixel on the draggable lens. Large surfaces have a separate pixel budget. Moving surfaces may temporarily render at lower resolution. The scheduler resolves them again after motion stops.

Use `window:SetGlass({Mode = "Reflection"})` for a polished, low-scatter surface. Normal is neutral, Oil adds thin-film edge color and Morph reverses curvature and raises scattering. Apply custom optical values in the same call after picking a mode. Each mode restores its preset values, preserving user tint, strength and quality.
 See [Tokens](../src/modules/Tokens.luau) for defaults and [Glass.Options](../src/modules/Glass.luau) for the complete list. Bind a custom lens with `WindUI.Glass.bind(host, {layer}, options)`. Pass real GuiObjects in back-to-front order. Use SetOptions, Invalidate and Destroy. The renderer can sample only supplied layers.

`WindUI.Motion.to(owner, key, from, target, apply, settings, finish)` accepts numeric endpoints and Mass, Damping, Stiffness, Delay and Blend. Retargeting the same channel retains velocity. Release custom tracks with `WindUI.Motion.cancel(owner)`.

The full window samples `GlassLayers` in screen coordinates, with the last layer on top. Pass GuiObjects in the same coordinate space as the window. A background color and an image backed by an EditableImage can be sampled. External asset textures, text, arbitrary shaders and the 3D camera are outside this sampler. Without a list the window uses an image parented to WindowGlass. It uses the local 1024 × 640 texture when available and a 640 × 400 procedural fallback. Set `BackgroundImage = false` to omit it, or pass an image URI for a static native background. The image moves and hides with the window. The example creates no full-screen wallpaper.

### Local image path

With local PNG loading, the Workspace demo prefers sprite sheets even when EditableImage is available. TypeScript renders four materials at two aspect ratios against the 960 × 194 satin strip. Each sheet stores 35 positions in 164 × 164 tiles with two pixels of padding. HD and Ultra interpolate neighboring tiles. Eco uses the nearest tile. The window crops its internal Fold image and a softened layer, with a separate nine-slice reflection. Switches and sliders sample an angled highlight while held.

These textures describe the bundled artwork. They cannot reproduce a live camera feed. Custom layers use the Luau sampling path when supported. Native UIBlur can also soften the scene behind it on supported clients. The sampled layer runs behind the chrome, independent of sidebar width. Disable sampled glass using `window:SetGlass({Enabled = false})`. HighContrast and low preferred transparency also suppress the lenses.

```luau
local window = WindUI:Window({
    Theme = "Obsidian",
    GlassLayers = {backdropFrame, editableImageLabel},
    Glass = {IOR = 1.48, GlassThickness = 11, Curvature = 1, Roughness = 0.12},
})
window:SetGlass({EdgeResponse = 1.15, DispersionIntensity = 0.025})
```

`IOR` ranges from 1 to 2.5. A positive `Curvature` produces convex displacement, zero flattens the lens and a negative value reverses it. Magnitude is capped at 2. `Roughness` adjusts scattering and softens highlights. `BlurRadius` overrides the frost preset. `EdgeResponse` scales the rim from 0.25 to 3. Use `ImageRefresh` in seconds to cache source pixels. When mutating the contents of an EditableImage in place, call `lens:Invalidate()` after edits to a custom lens or opt into `Continuous` refresh. Movement and changes to ImageContent are tracked automatically.

Use `WindUI:SetTheme(name)` for Obsidian, LiquidGlass, HighContrast, Light, Dark, Emerald or a registered custom theme. Follow the factory pattern in src/themes and keep the fallback keys intact.
