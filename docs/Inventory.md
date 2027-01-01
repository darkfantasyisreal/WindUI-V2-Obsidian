# WindUI 2.0.2 → Matrix • source inventory

Snapshot at b9e6f61. Static scan of project modules and examples. Counts include declarations in comments. The separate Icons Git dependency and generated bundle are excluded.

Module | Lines | Methods | Signals / listeners
---|---:|---|---:
`client/EditableImageTest.client.luau` | 127 |  | 2
`client/Example.client.luau` | 1271 |  | 3
`client/Example2.client.luau` | 1158 |  | 3
`client/Metatabletests.client.luau` | 13 |  | 0
`client/StudioCamera.client.luau` | 27 |  | 0
`client/glasstests.client.luau` | 167 |  | 2
`server/init.server.luau` | 1 |  | 0
`src/components/core/island/init.luau` | 1062 | New, RefreshActivities, Activity, Show, ShowAsBig, HideBig, Hide | 9
`src/components/core/island/templates/Buttons.luau` | 60 | New | 0
`src/components/core/island/templates/Title.luau` | 153 | New | 0
`src/components/core/island/templates/init.luau` | 7 |  | 0
`src/components/core/search/Filter.luau` | 54 | Filter | 0
`src/components/core/search/init.luau` | 252 | New, Refresh, Close | 4
`src/components/core/settings/Usage.luau` | 159 |  | 4
`src/components/core/settings/init.luau` | 128 | Init, Open, Close | 0
`src/components/elements/Accordion.luau` | 7 | New | 0
`src/components/elements/Button.luau` | 35 | New | 1
`src/components/elements/ButtonGroup.luau` | 55 | New | 1
`src/components/elements/Checkbox.luau` | 44 | New, Set | 0
`src/components/elements/Code.luau` | 8 | New | 0
`src/components/elements/Colorpicker.luau` | 175 | New, Set | 0
`src/components/elements/Divider.luau` | 62 | New, Destroy | 1
`src/components/elements/Dropdown.luau` | 131 | New, Set, Select, Refresh | 1
`src/components/elements/Group.luau` | 130 | New, Destroy | 1
`src/components/elements/HStack.luau` | 108 | New, Destroy | 0
`src/components/elements/Image.luau` | 7 | New | 0
`src/components/elements/Input.luau` | 54 | New, Set | 0
`src/components/elements/Keybind.luau` | 140 | New, Set | 1
`src/components/elements/Label.luau` | 57 | New, Set, Destroy | 0
`src/components/elements/Paragraph.luau` | 9 | New | 0
`src/components/elements/Progress.luau` | 53 | New, Set, SetMax, SetMin | 0
`src/components/elements/Slider.luau` | 79 | New, Set, SetMax, SetMin | 1
`src/components/elements/Space.luau` | 29 | New, Destroy | 0
`src/components/elements/Switch.luau` | 42 | New, Set | 0
`src/components/elements/VStack.luau` | 66 | New, Destroy | 0
`src/components/elements/Viewport.luau` | 7 | New | 0
`src/components/elements/init.luau` | 3 |  | 0
`src/components/ui/Accordion.luau` | 295 | New, Open, Close, SetIcon, SetTitle, SetContent, Destroy | 3
`src/components/ui/AdvancedDialog.luau` | 382 | New, Open, Close | 1
`src/components/ui/Border.luau` | 145 | New | 0
`src/components/ui/BottomButton.luau` | 304 | Init, Hide, Show, New | 4
`src/components/ui/Button.luau` | 535 | New, ShowStroke, HideStroke, SetIcon, SetCustomColor, SetTitle | 9
`src/components/ui/Checkbox.luau` | 121 | New, Set | 3
`src/components/ui/Code.luau` | 209 | New, SetCode, SetTitle, Destroy | 1
`src/components/ui/Colorpicker.luau` | 1320 | New, Set | 4
`src/components/ui/Dropdown.luau` | 1040 | New, Open, Close, Set, SetOptions, Select, Refresh | 7
`src/components/ui/Element.luau` | 573 | New, SetShape, SetIcon, SetTitle, SetContent, Destroy | 10
`src/components/ui/Image.luau` | 147 | New, Set, SetAspectRatio, SetHeight, Destroy | 1
`src/components/ui/Input.luau` | 122 | New, Set, ShowStroke, HideStroke | 3
`src/components/ui/KeySystem.luau` | 580 | New | 0
`src/components/ui/Modal.luau` | 161 | New, Open, Close | 1
`src/components/ui/Notification.luau` | 443 | Init, New, Show, Hide | 2
`src/components/ui/Radial.luau` | 14 | New | 0
`src/components/ui/Select.luau` | 406 | New, Update, Select, GetOption | 5
`src/components/ui/Slider.luau` | 908 | New, Set, SetMin, SetMax | 7
`src/components/ui/StretchButton.luau` | 309 | New, SetIcon | 5
`src/components/ui/Switch.luau` | 676 | New, Set | 7
`src/components/ui/Tab.luau` | 651 | Init, SelectTab, New, SetIcon, SetTitle, Tag | 9
`src/components/ui/Tag.luau` | 162 | New, SetAccentColor, SetTitleColor, SetIconColor, SetTitle, SetIcon, Show, Hide | 0
`src/components/ui/Tooltip.luau` | 192 | New, Show, Hide | 1
`src/components/ui/Viewport.luau` | 246 | New, Focus, Destroy | 6
`src/components/ui/Window.luau` | 2223 | New, SetEnabled, SetAnonymous, Open, Close, Destroy, ShowSomething, HideSomething, Tab, Tag, Dialog, AdvancedDialog, BottomButton, SetTitle | 26
`src/init.luau` | 123 | Init, AddLanguage, SetLanguage, LoadAsset, Window, Notification, KeySystem | 0
`src/modules/config/init.luau` | 183 | Init, SetPath, Save, Load, SaveChanges | 0
`src/modules/creator/CloneRef.luau` | 7 | CloneRef | 0
`src/modules/creator/Color.luau` | 67 | Luminance, Contrast, GetPerceivedBrightness, GetTextColorForHSB, GetContrastColor | 0
`src/modules/creator/DefaultProperties.luau` | 77 |  | 0
`src/modules/creator/Drag.luau` | 162 | Init, New, Enable, Disable | 3
`src/modules/creator/DynamicShape.luau` | 818 | Init, New, SetRadius, SetType, GetRadius, GetType | 1
`src/modules/creator/FileSystem.luau` | 366 | FixFilename, IsFolder, IsFile, MakeFolder, WriteFile, ReadFile, DeleteFile, DeleteFolder, ListFiles, Init | 0
`src/modules/creator/Highlighter.luau` | 266 | Run | 0
`src/modules/creator/Icons.luau` | 80 | Init, ParseIconString, GetIcon, GetImage | 0
`src/modules/creator/Language.luau` | 133 | SetLanguage, GetText, RegisterTextObject, UnregisterTextObject, UpdateObject, UpdateAllObjects, GetAvailableLanguages, Init | 0
`src/modules/creator/New.luau` | 107 | New, Init | 0
`src/modules/creator/Services.luau` | 31 |  | 0
`src/modules/creator/Signal.luau` | 37 | Init, New | 0
`src/modules/creator/Text.luau` | 116 | Init, New, Set | 0
`src/modules/creator/Theme.luau` | 341 | Init, SetTheme, AddObject, SetThemeTag, UpdateTheme, RebuildThemeKeys, NormalizeThemeValue, ResolveGradientValue, ResolveThemeProperty, GetProperty, RemoveObject, OnThemeChange | 0
`src/modules/creator/Tween.luau` | 222 | StopTween, RegisterTween, Init, Tween, CustomTween | 2
`src/modules/creator/init.luau` | 457 | IsExploit, SetUIScale, SetFont, UpdateFont, SetColor, SetGradient, AddSignal, GenerateGUID, GetCursor, GetOverflow, GetOverflowMultiplier, GetStretch, IsInputClick, IsInputMove, IsInputExist, IsPointInFrame, AddInput, RemoveInput, CompareInputs, LookAt, GetPaddingByScreenRadius, HashString, LoadAsset, Init | 5
`src/modules/refraction/init.luau` | 1690 | Invalidate, Render, CollectLayers, Bind, Update, SetOptions, Destroy | 4
`src/modules/threed/init.luau` | 115 | ResetSize, New, SetOffset | 3
`src/themes/Dark.luau` | 88 |  | 0
`src/themes/Emerald.luau` | 27 |  | 0
`src/themes/Fallbacks.luau` | 284 |  | 0
`src/themes/Light.luau` | 127 |  | 0
`src/themes/init.luau` | 13 |  | 0
`src/types/init.luau` | 2275 |  | 0
