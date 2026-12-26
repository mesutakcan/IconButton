/*
IconButton
AHK v2 button class with icon support (extends Gui.Button)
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
  btn := IconButton(gui, options, text)
  btn.SetIcon(file, index, size, position)
  btn.ClearIcon()
  btn.IconSize := 24

SetIcon parameters:
--------------------
  file     : Icon source file (dll, exe, ico)
  index    : 1-based icon index (default: 1)
  size     : Logical icon size in px (default: IconSize, initially 16)
  position : "left" | "right" | "top" | "bottom" | "center" (default: "left")
             Case-insensitive. Ignored when the button has no text (icon is
             centered). With text, "center" behaves like "left".
  Returns false and keeps the current icon if the file cannot be loaded.

Features:
---------
  • Extends Gui.Button — events receive the IconButton object itself.
  • Grayscale icon while disabled, including icons without an alpha channel.
  • IconSize property to resize the icon at runtime.
  • Layout is updated on Text, Move and SetFont.
  • Icon size is scaled to the window's DPI when the icon is applied.

Note:
-----
  Change the button through its own members. External changes such as
  ControlSetText or ControlSetEnabled do not update the icon.
*/

#Requires AutoHotkey v2.0

class IconButton extends Gui.Button {
	static _alignMap := Map("left", 0, "right", 1, "top", 2, "bottom", 3, "center", 4)

	; Declared for static analysis. __Init does not run for a re-based control,
	; so the actual values are assigned in Call().
	_text := ""
	_hIL := 0
	_hILGray := 0
	_hIcon := 0
	_file := ""
	_index := 1
	_size := 16
	_scaledSize := 0
	_position := "left"
	_origTextAlign := 0

	static Call(guiObj, options := "", text := "") {
		btn := guiObj.Add("Button", options, text)
		btn.base := this.Prototype

		btn._text := text
		btn._hIL := 0
		btn._hILGray := 0 ; created on first disable
		btn._hIcon := 0 ; source for the grayscale copy
		btn._file := ""
		btn._index := 1
		btn._size := 16
		btn._scaledSize := 0
		btn._position := "left"
		btn._origTextAlign := DllCall("GetWindowLong", "Ptr", btn.Hwnd, "Int", -16, "Int") & 0x0300
		return btn
	}

	__Delete() => this._DestroyAll()

	Text {
		get => this._text
		set {
			this._text := value
			this._Relayout()
		}
	}

	Enabled {
		get => super.Enabled
		set {
			super.Enabled := value
			this._ApplyIL()
		}
	}

	IconSize {
		get => this._size
		set {
			if value <= 0
				throw ValueError("IconSize must be greater than zero.", -1, value)
			this._size := value
			if this._file != ""
				this.SetIcon(this._file, this._index, value, this._position)
		}
	}

	Move(x?, y?, w?, h?) {
		super.Move(x?, y?, w?, h?)
		this._Relayout()
	}

	SetFont(options?, fontName?) {
		super.SetFont(options?, fontName?)
		this._Relayout()
	}

	SetIcon(file, index := 1, size?, position := "left") {
		size := size ?? this._size
		position := StrLower(position)
		if size <= 0
			throw ValueError("Icon size must be greater than zero.", -1, size)
		if !IconButton._alignMap.Has(position)
			throw ValueError("Invalid icon position.", -1, position)

		scaledSize := this._ScaleSize(size)
		hIL := this._CreateImageList(scaledSize)
		if !IL_Add(hIL, file, index) {
			DllCall("ImageList_Destroy", "Ptr", hIL)
			return false
		}

		; The old resources are freed only after the new ImageList is applied
		oldIL := this._hIL, oldGray := this._hILGray, oldIcon := this._hIcon

		this._file := file
		this._index := index
		this._size := size
		this._position := position
		this._scaledSize := scaledSize
		this._hIL := hIL
		this._hILGray := 0
		this._hIcon := DllCall("ImageList_GetIcon", "Ptr", hIL, "Int", 0, "UInt", 0, "Ptr")
		this._Relayout()

		this._Free(oldIL, oldGray, oldIcon)
		return true
	}

	ClearIcon() {
		this._SetImageList(0)
		this._SetTextAlign(this._origTextAlign)
		this._DestroyAll()
		this._file := ""
		this._Relayout()
	}

	; --- Private helpers ---

	_Relayout() {
		super.Text := this._RenderText()
		this._ApplyIL()
	}

	_ScaleSize(size) {
		dpi := DllCall("GetDpiForWindow", "Ptr", this.Hwnd, "UInt") ; Windows 10+
		if !dpi {
			hDC := DllCall("GetDC", "Ptr", 0, "Ptr")
			dpi := DllCall("GetDeviceCaps", "Ptr", hDC, "Int", 90, "Int") ; LOGPIXELSY
			DllCall("ReleaseDC", "Ptr", 0, "Ptr", hDC)
		}
		return Round(size * dpi / 96)
	}

	; A space next to the icon creates a visual gap in horizontal layouts.
	_RenderText() {
		text := this._text
		if text = "" || !this._hIL
			return text
		switch this._position {
			case "left", "center":
				return " " text
			case "right":
				return text " "
			default:
				return text
		}
	}

	_ApplyIL() {
		if !this._hIL
			return

		hIL := this._hIL
		if !this.Enabled {
			if !this._hILGray
				this._hILGray := this._BuildGrayscaleIL(this._hIcon, this._scaledSize)
			hIL := this._hILGray
		}

		mL := 0, mT := 0, mR := 0, mB := 0
		align := 4 ; BUTTON_IMAGELIST_ALIGN_CENTER
		textAlign := this._origTextAlign

		if this._text != "" {
			position := this._position = "center" ? "left" : this._position
			align := IconButton._alignMap[position]
			switch position {
				case "left", "right":
					side := Max(0, Round((this._GetClientWidth() - this._scaledSize - this._MeasureText()) / 2))
					if position = "left"
						mL := side, textAlign := 0x0100 ; BS_LEFT
					else
						mR := side, textAlign := 0x0200 ; BS_RIGHT
				case "top":
					mT := this._ScaleSize(4), mB := this._ScaleSize(2)
				case "bottom":
					mB := this._ScaleSize(4), mT := this._ScaleSize(2)
			}
		}

		this._SetTextAlign(textAlign)
		this._SetImageList(hIL, align, mL, mT, mR, mB)
	}

	_SetImageList(hIL, align := 0, mL := 0, mT := 0, mR := 0, mB := 0) {
		Psz := A_PtrSize
		BIL := Buffer(Psz = 8 ? 32 : 24, 0) ; BUTTON_IMAGELIST
		NumPut("Ptr", hIL, BIL, 0)
		NumPut("Int", mL, "Int", mT, "Int", mR, "Int", mB, "UInt", align, BIL, Psz)
		SendMessage(0x1602, 0, BIL.Ptr, this.Hwnd) ; BCM_SETIMAGELIST
	}

	_GetClientWidth() {
		rc := Buffer(16, 0)
		DllCall("GetClientRect", "Ptr", this.Hwnd, "Ptr", rc)
		return NumGet(rc, 8, "Int")
	}

	_MeasureText() {
		text := super.Text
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

	; alignBits: BS_LEFT = 0x0100, BS_RIGHT = 0x0200, BS_CENTER = 0x0300
	_SetTextAlign(alignBits) {
		style := DllCall("GetWindowLong", "Ptr", this.Hwnd, "Int", -16, "Int")
		if (style & 0x0300) = alignBits
			return
		DllCall("SetWindowLong", "Ptr", this.Hwnd, "Int", -16, "Int", (style & ~0x0300) | alignBits)
		DllCall("InvalidateRect", "Ptr", this.Hwnd, "Ptr", 0, "Int", 1)
	}

	_CreateImageList(size) => DllCall("ImageList_Create",
		"Int", size, "Int", size, "UInt", 0x21, "Int", 1, "Int", 0, "Ptr") ; ILC_COLOR32 | ILC_MASK

	; Returns an ImageList holding a grayscale copy of hIcon, or 0 on failure.
	_BuildGrayscaleIL(hIcon, size) {
		bi := Buffer(40, 0) ; BITMAPINFOHEADER, negative height = top-down
		NumPut("UInt", 40, "Int", size, "Int", -size, "UShort", 1, "UShort", 32, bi)

		hDC := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
		hBmp := DllCall("CreateDIBSection", "Ptr", hDC, "Ptr", bi, "UInt", 0,
			"Ptr*", &pBits := 0, "Ptr", 0, "UInt", 0, "Ptr")
		if !hBmp {
			DllCall("DeleteDC", "Ptr", hDC)
			return 0
		}
		hOld := DllCall("SelectObject", "Ptr", hDC, "Ptr", hBmp, "Ptr")

		this._DrawIcon(hDC, hIcon, size, 0x0003) ; DI_NORMAL

		; Work on a copy: the mask pass below overwrites the DIB
		byteCount := size * size * 4
		pixels := Buffer(byteCount)
		DllCall("RtlMoveMemory", "Ptr", pixels, "Ptr", pBits, "UPtr", byteCount)

		hasAlpha := false
		loop size * size {
			off := (A_Index - 1) * 4 ; BGRA
			gray := (NumGet(pixels, off + 2, "UChar") * 77
				+ NumGet(pixels, off + 1, "UChar") * 150
				+ NumGet(pixels, off, "UChar") * 29) >> 8
			NumPut("UChar", gray, "UChar", gray, "UChar", gray, pixels, off)
			if NumGet(pixels, off + 3, "UChar")
				hasAlpha := true
		}

		; Icons without an alpha channel store transparency in the mask (white = transparent)
		if !hasAlpha {
			this._DrawIcon(hDC, hIcon, size, 0x0001) ; DI_MASK
			loop size * size {
				off := (A_Index - 1) * 4
				if NumGet(pBits, off, "UChar")
					NumPut("UInt", 0, pixels, off)
				else
					NumPut("UChar", 255, pixels, off + 3)
			}
		}

		DllCall("RtlMoveMemory", "Ptr", pBits, "Ptr", pixels, "UPtr", byteCount)
		DllCall("SelectObject", "Ptr", hDC, "Ptr", hOld)
		DllCall("DeleteDC", "Ptr", hDC)

		hIL := this._CreateImageList(size)
		DllCall("ImageList_Add", "Ptr", hIL, "Ptr", hBmp, "Ptr", 0, "Int")
		DllCall("DeleteObject", "Ptr", hBmp)
		return hIL
	}

	; GdiFlush is required before the DIB bits are accessed directly.
	_DrawIcon(hDC, hIcon, size, flags) {
		DllCall("DrawIconEx", "Ptr", hDC, "Int", 0, "Int", 0, "Ptr", hIcon,
			"Int", size, "Int", size, "UInt", 0, "Ptr", 0, "UInt", flags)
		DllCall("gdi32\GdiFlush")
	}

	_Free(hIL, hILGray, hIcon) {
		if hIL
			DllCall("ImageList_Destroy", "Ptr", hIL)
		if hILGray
			DllCall("ImageList_Destroy", "Ptr", hILGray)
		if hIcon
			DllCall("DestroyIcon", "Ptr", hIcon)
	}

	_DestroyAll() {
		this._Free(this._hIL, this._hILGray, this._hIcon)
		this._hIL := 0, this._hILGray := 0, this._hIcon := 0
	}
}
