# WindUI V2 Obsidian

This fork modifies [Footagesus/windui-v2 at b9e6f61](https://github.com/Footagesus/windui-v2/tree/b9e6f618b99828f2776d8bdfa0bcdd5206b0c491). Every window goes through the original V2 `src/components/ui/Window.luau`. The tab registry, Creator, Island, settings, flags and configuration remain in use.

Obsidian is the default appearance. One curved glass surface spans the sidebar, toolbar and content area. The background fades from charcoal to black. Light moves across the glass as the window opens. The three titlebar buttons destroy, minimize and zoom the window. The background image stays within the window. Short windows keep the icon, name and description above the tab list. On narrow screens, the same details move to the toolbar. The sidebar button reveals the tab list and pinned window actions. Use the gear for settings.

## KawaiiLua demo

Run [WindUI Usage.luau](dist/WindUI%20Usage.luau) to fetch `dist/main.luau` from the main branch of `darkfantasyisreal/WindUI-V2-Obsidian`. It uses `game:HttpGet` for public access and `syn.request` for the GitHub Contents API. For a private repo, pass `{ GitHubToken = readOnlyToken }` to the usage chunk at runtime. Supply a read-only credential scoped to this repository outside the script. Keep the [local images](dist/WindUI) in `workspace/WindUI` for the sprite effects. Run `npm run bundle` to regenerate the library and usage script.

Open **Workspace** to try the lens. Change **Appearance → Glass material** for Normal, Reflection, Oil or Morph. The compact caption for Reflection is Mirror. **Elements** has three fixed tabs above independently scrolling controls. The Studio demo and the local script share the same example modules.

Open [WindUI-Glass.html](dist/WindUI-Glass.html) offline to compare materials. Drag the lens or use the arrow keys. Both aspect ratios use the same sprite sheets as the local demo. On narrow screens, the [sidebar menu](docs/previews/sidebarOpen.png) expands from the toolbar. Reduced motion makes it open immediately.

Try [Language](docs/previews/dropdown390.png) under Controls and [Theme](docs/previews/themeMenu606.png) under Settings. The full row opens each menu. Select a single item to close it. MultiSelect keeps the list open while you make changes.

## Try it in Studio

Open [MatrixShowcase.rbxl](dist/MatrixShowcase.rbxl) and press Play. Open **Examples → V2 Sliders** for the [three V2 examples](examples/V2Sliders.luau) and the drag sensitivity comparison. To integrate the library into a place, import [WindUI.rbxm](dist/WindUI.rbxm) into ReplicatedStorage and start from a LocalScript.

```luau
local WindUI = require(game.ReplicatedStorage:WaitForChild("WindUI"))
local window = WindUI:Window({ Title = "Studio tools", Search = true })
local tab = window:Tab({ Title = "Controls", Icon = "lucide:sliders-horizontal" })
tab:Switch({ Title = "Enabled", Value = true })
tab:Slider({ Title = "Volume", Value = 50 })
tab:Slider({ Title = "Effort", Mode = "Effort", Flag = "Depth", Value = 3 })
tab:Input({ Title = "Name", Clearable = true, MaxLength = 40 })
window:Chatbox({ Title = "Local chat" })
window:Open()
```

See [the showcase](examples/Showcase.luau), [API notes](docs/Matrix.md), [migration guide](docs/Migration.md), [test report](docs/Testing.md), [design references](docs/Design.md), [upstream inventory](docs/Inventory.md) and [changelog](changelog.md).

### Preview

[Watch the current showcase](docs/previews/WindUI-Showcase.mp4) · [Compact sidebar](docs/previews/WindUI-Sidebar.mp4) · [Glass demo](dist/WindUI-Glass.html)

Run `npm run showcase:film` to create the 22-second showcase and the 12-second phone slider video. See the [capture workflow](docs/Testing.md#reproducing-the-previews) for dependencies and output paths.

Hold Glass quality in Workspace and slide between modes. Drag Refraction to change the lens strength. The sample uses the same Luau optics as the window. These images approximate Roblox layout from the visible controls, using the renderer’s sampled textures. See [test limits](docs/Testing.md).

![Workspace](docs/previews/workspace1366.png)
[V2 sliders](docs/previews/sliders390.png) · [Drag sensitivity](docs/previews/drag390.png) · [Mobile workspace](docs/previews/workspace390.png) · [Held selector](docs/previews/hold390.png) · [Landscape](docs/previews/workspace844.png) · [Slider held](docs/previews/slider844.png) · [Chat](docs/previews/chat390.png) · [Appearance](docs/previews/appearance390.png)

## Build

This snapshot includes [Footagesus/Icons](https://github.com/Footagesus/Icons/tree/46d30c19ba7bc601d6ec794a48dc3a89568b1eec) under `src/modules/Icons` with its [license](src/modules/Icons/LICENSE). Install the tools in `rokit.toml`. Run `npm run serve` for the upstream project or `npm run showcase` for the demo. Run `npm test`, `npm run build:showcase`, `npm run bundle` and `lune run tests/Artifacts` to regenerate and verify the artifacts. For PNG previews, install the development dependencies with Node 22.15 or later and run `npm run preview`. Images are written to `tests/out` at 2× by default.

## Upstream WindUI V2 reference

The following is the upstream README, including its original preview image and links.

<div align="center">
    <picture>
        <source width="118" media="(prefers-color-scheme: dark)" srcset="/public/title-windui-v2-dark.svg">
        <source width="118" media="(prefers-color-scheme: light)" srcset="/public/title-windui-v2-light.svg">
        <img width="118" alt=".ftgs" src="/public/title-windui-v2-dark.svg">
    </picture>
</div>
<br/>

<img src="/public/preview-3.png" alt="Preview" />

<div align="center">
    <a href="https://obranchy.github.io/docs/windui-v2/introduction" title="Documentation"><picture>
        <source height="38" media="(prefers-color-scheme: dark)" srcset="/public/button-documentation-dark.svg">
        <source height="38" media="(prefers-color-scheme: light)" srcset="/public/button-documentation-light.svg">
        <img height="38" alt="Documentation" src="/public/button-documentation-dark.svg">
    </picture></a>
    <a href="https://discord.com/invite/ftgs-development-hub-1300692552005189632" title="Discord"><picture>
        <source height="38" media="(prefers-color-scheme: dark)" srcset="/public/button-discord-dark.svg">
        <source height="38" media="(prefers-color-scheme: light)" srcset="/public/button-discord-light.svg">
        <img height="38" alt="Discord" src="/public/button-discord-dark.svg">
    </picture></a>

</div>
