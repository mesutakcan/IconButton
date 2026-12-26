# SimpleIconButton

A lightweight AutoHotkey v2 button class that adds an optional icon to a standard GUI button. The icon is placed to the left of the text, and the icon-and-text group is centered on the button. Icon-only buttons are supported too.

Use this variant when you do not need the additional features of the full [`IconButton`](../IconButton.ahk) class, such as configurable icon positions, runtime icon resizing, or grayscale rendering when disabled.

![Screenshot](../../docs/examples_simpleiconbutton_screenshot.png)

## Requirements

- AutoHotkey v2.0 or later
- Windows

## Quick start

Include the class from your script and pass the GUI, button options, text, icon file, icon index, and icon size:

```ahk
#Requires AutoHotkey v2.0
#Include src\Simple IconButton\SimpleIconButton.ahk

myGui := Gui(, "Simple IconButton")
iconFile := A_WinDir "\System32\shell32.dll"

btn := SimpleIconButton(myGui, "w180 h40", "Settings", iconFile, 22, 32)
myGui.Show()
```

The icon file is optional. Omit it to create a regular text button:

```ahk
textButton := SimpleIconButton(myGui, "w180 h40", "Text Only")
```

For an icon-only button, pass an empty string for the text:

```ahk
iconButton := SimpleIconButton(myGui, "w48 h40", "", iconFile, 18, 24)
```

## Constructor

```ahk
SimpleIconButton(gui, options := "", text := "", iconfile := "", iconindex := 1, iconsize := 16)
```

| Parameter | Description |
| --- | --- |
| `gui` | Parent `Gui` object. |
| `options` | Standard button options, such as `"w180 h40"`. Defaults to an empty string. |
| `text` | Button label. Defaults to an empty string. |
| `iconfile` | Optional path to an icon source file, such as a `.dll`, `.exe`, or `.ico`. If omitted, no icon is shown. If the icon cannot be loaded, no error is raised and no icon appears. |
| `iconindex` | 1-based icon index in the source file. Defaults to `1`. |
| `iconsize` | Logical icon size in pixels; it is scaled to the window's DPI when the button is created. Defaults to `16`. |

The class extends `Gui.Button`, so standard button properties, methods, and events are available. When an icon is set, it is always on the left; its position cannot be changed.

The layout is calculated once, when the button is created. The icon is not rescaled if the window's DPI changes later, and the alignment is not updated if you change the button's text, size, or font. Use `IconButton` if you need to change the text at runtime.

## Example

Run [`Examples SimpleIconButton.ahk`](Examples%20SimpleIconButton.ahk) from this folder to see text-only, icon-only, and icon-plus-text buttons at different sizes.

For the full-featured class and project documentation, see the [main README](../../README.md).
