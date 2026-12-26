/*
SimpleIconButton Usage Examples

Mesut Akcan
26/12/2026

github: https://github.com/mesutakcan
blog: https://mesutakcan.blogspot.com
youtube: https://www.youtube.com/mesutakcan
*/

#Requires AutoHotkey v2.0
#SingleInstance Force
#Include SimpleIconButton.ahk

g := Gui(, "SimpleIconButton Test")
g.SetFont("s10")

iconfile := A_WinDir "\System32\shell32.dll"

; Text only (no icon)
btn5 := SimpleIconButton(g, "xm w180 h40", "Text Only")

; Icon only (no text)
g.Add("Text", "xm y+10", "Icon only (no text)")
SimpleIconButton(g, "xm w68 h68 Section", "", iconfile, 18, 48)
SimpleIconButton(g, "x+5 w52 h52", "", iconfile, 19, 32)
SimpleIconButton(g, "x+5 w44 h44", "", iconfile, 20, 24)

btnSave := SimpleIconButton(g, "x+5 w44 h44", "", iconfile, 259)
btnCut := SimpleIconButton(g, "x+5 w36 h36", "", iconfile, 260, 16)

; Icon + Text
g.Add("Text", "xm ys+70", "Icon + Text")
SimpleIconButton(g, "xm w180 h40", "Folder", iconfile, 4)

; Icon + Text (different icon)
SimpleIconButton(g, "xm w180 h42", "Settings", iconfile, 22, 32)

SimpleIconButton(g, "xm w180 h42 Disabled", "Disabled", iconfile, 18, 32)

SimpleIconButton(g, "xm w65", "OK", iconfile, 295)
btnClose := SimpleIconButton(g, "x+5 w80", "Close", iconfile, 132)
btnClose.OnEvent("Click", (*) => ExitApp())

g.Show()
Esc:: ExitApp