/*
SimpleIconButton
AHK v2 simple button class with icon support (extends Gui.Button)
-------------------------------------------
Version: 1.2
26/12/2026

https://github.com/mesutakcan/IconButton

-------------------------------------------
Mesut Akcan
github: https://github.com/mesutakcan
blog: https://mesutakcan.blogspot.com
youtube: https://www.youtube.com/mesutakcan
--------------------------------------------

Usage:
------
  btn := SimpleIconButton(gui, options, text, iconfile, iconindex, iconsize)

Parameters:
-----------
  gui      : Gui object
  options  : Button options (default: "")
  text     : Button text (optional, default: "")
  iconfile : Icon source file - dll, exe, ico (optional, no icon if omitted)
  iconindex: 1-based icon index (default: 1)
  iconsize : Icon size in px — logical, DPI-independent (default: 16)

  Icon is always placed to the left of the text.
  Icon+text combination is always centered on the button.

Features:
---------
  • Extends Gui.Button — all standard button properties/methods available.
  • Icon size is scaled to the window's DPI when the button is created.
*/

#Requires AutoHotkey v2.0

class SimpleIconButton extends Gui.Button {

	; Instance properties (declared for static analysis; assigned in Call())
	_iconfile := ""
	_iconindex := 1
	_iconsize := 16

	; Factory — called when user writes SimpleIconButton(gui, ...)
	static Call(guiObj, options := "", text := "", iconfile := "", iconindex := 1, iconsize := 16) {
		; If both icon and text exist, add a leading space for visual gap
		displayText := (text != "" && iconfile != "") ? " " text : text

		btn := guiObj.Add("Button", options, displayText)
		btn.base := this.Prototype

		btn.DefineProp("_iconfile", { Value: iconfile })
		btn.DefineProp("_iconindex", { Value: iconindex })
		btn.DefineProp("_iconsize", { Value: iconsize })
		btn.DefineProp("_hIL", { Value: 0 })
		btn.DefineProp("_scaledSize", { Value: 0 })

		if iconfile != ""
			btn._BuildIcon()

		return btn
	}

	__Delete() => this._DestroyIL()

	; --- Private helpers ---

	; Builds the ImageList and applies it to the button.
	_BuildIcon() {
		scaledSize := this._ScaleSize(this._iconsize)
		this.DefineProp("_scaledSize", { Value: scaledSize })

		hIL := DllCall("ImageList_Create",
			"Int", scaledSize, "Int", scaledSize, "UInt", 0x21, "Int", 1, "Int", 0, "Ptr")
		IL_Add(hIL, this._iconfile, this._iconindex)
		this.DefineProp("_hIL", { Value: hIL })

		this._SendIL(hIL)
	}

	; Returns the DPI-scaled pixel count for a logical size value.
	; Uses GetDpiForWindow (Win 10+) with a GetDeviceCaps fallback.
	_ScaleSize(size) {
		dpi := DllCall("GetDpiForWindow", "Ptr", this.Hwnd, "UInt")
		if !dpi {
			hDC := DllCall("GetDC", "Ptr", 0, "Ptr")
			dpi := DllCall("GetDeviceCaps", "Ptr", hDC, "Int", 90, "Int") ; LOGPIXELSY
			DllCall("ReleaseDC", "Ptr", 0, "Ptr", hDC)
		}
		return Round(size * dpi / 96)
	}

	; Fills and sends a BUTTON_IMAGELIST structure for the given ImageList handle.
	_SendIL(hIL) {
		scaledSize := this._scaledSize
		text := this.Text
		mL := 0, mT := 0, mR := 0, mB := 0

		if text = "" {
			align := 4 ; BUTTON_IMAGELIST_ALIGN_CENTER
		} else {
			align := 0 ; BUTTON_IMAGELIST_ALIGN_LEFT
			client := this._GetClientSize()
			tw := this._MeasureText()
			totalW := scaledSize + tw
			mL := Max(0, Round((client.W - totalW) / 2))
			this._SetTextAlign(0x0100) ; BS_LEFT
		}

		Psz := A_PtrSize
		BIL := Buffer(Psz = 8 ? 32 : 24, 0)
		NumPut("Ptr", hIL, BIL, 0)
		NumPut("Int", mL, BIL, Psz)
		NumPut("Int", mT, BIL, Psz + 4)
		NumPut("Int", mR, BIL, Psz + 8)
		NumPut("Int", mB, BIL, Psz + 12)
		NumPut("UInt", align, BIL, Psz + 16)

		SendMessage(0x1602, 0, BIL.Ptr, this.Hwnd) ; BCM_SETIMAGELIST
	}

	; Returns the button's client area dimensions as an object {W, H}.
	_GetClientSize() {
		rc := Buffer(16, 0)
		DllCall("GetClientRect", "Ptr", this.Hwnd, "Ptr", rc.Ptr)
		return { W: NumGet(rc, 8, "Int"), H: NumGet(rc, 12, "Int") }
	}

	; Measures the pixel width of the button's current text using the button's font.
	_MeasureText() {
		text := this.Text
		if text = ""
			return 0
		hDC := DllCall("GetDC", "Ptr", this.Hwnd, "Ptr")
		hFont := SendMessage(0x0031, 0, 0, this.Hwnd) ; WM_GETFONT
		hOld := DllCall("SelectObject", "Ptr", hDC, "Ptr", hFont, "Ptr")
		rc := Buffer(16, 0)
		; DT_CALCRECT: widest line, "&" prefixes excluded
		DllCall("DrawTextW", "Ptr", hDC, "Str", text, "Int", -1, "Ptr", rc, "UInt", 0x400)
		DllCall("SelectObject", "Ptr", hDC, "Ptr", hOld)
		DllCall("ReleaseDC", "Ptr", this.Hwnd, "Ptr", hDC)
		return NumGet(rc, 8, "Int")
	}

	; Sets the button's text-alignment style bits (BS_LEFT / BS_RIGHT / BS_CENTER).
	_SetTextAlign(alignBits) {
		GWL_STYLE := -16
		getFn := A_PtrSize = 8 ? "GetWindowLongPtr" : "GetWindowLong"
		setFn := A_PtrSize = 8 ? "SetWindowLongPtr" : "SetWindowLong"
		cur := DllCall(getFn, "Ptr", this.Hwnd, "Int", GWL_STYLE, "Ptr")
		DllCall(setFn, "Ptr", this.Hwnd, "Int", GWL_STYLE,
			"Ptr", (cur & ~0x0300) | alignBits, "Ptr")
		DllCall("InvalidateRect", "Ptr", this.Hwnd, "Ptr", 0, "Int", 1)
	}

	; Frees the ImageList handle.
	_DestroyIL() {
		if this._hIL {
			DllCall("ImageList_Destroy", "Ptr", this._hIL)
			this.DefineProp("_hIL", { Value: 0 })
		}
	}
}