(*
 * colorful - simple 2D sideview shooter
 * Copyright (C) 2022-2027 suve (a.k.a. Artur Frenszek-Iwicki)
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License, version 3,
 * as published by the Free Software Foundation.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 *)
Unit menus;

{$INCLUDE defines.inc}

Interface

Uses
	SDL2;

Const
	CHOICE_QUIT = '!';
	CHOICE_BACK = '~';
	CHOICE_NONE = '?';

Type
	TCallback = Procedure is nested;
	TItemCallback = Procedure(Key: Char) is nested;

	PMenu = ^TMenu;
	TMenu = object
		Private Type
			TMenuItem = record
				Key: Char;
				Caption: AnsiString;
				Colour: PSDL_Colour;
				OnLeft: TItemCallback;
				OnEnter: TItemCallback;
				OnRight: TItemCallback;
				Width: uInt;
			end;
		Private
			Items: Array of TMenuItem;
			Count: sInt;
			Selected: sInt;

			OnBack: TCallback;
			OnQuit: TCallback;

			FontScale: uInt;
			Top, Bottom, VertSpacing: uInt;

			OffsetsAreDirty: Boolean;
			Procedure RecalculateOffsets();
			Procedure SetItemCaption(Index: sInt; Caption: AnsiString);
		Public
			Function AddItem(Key: Char; Caption: AnsiString; Colour: PSDL_Colour): sInt; Overload;
			Function AddItem(
				Key: Char;
				Caption: AnsiString;
				Colour: PSDL_Colour;
				OnLeft, OnEnter, OnRight: TItemCallback
			): sInt; Overload;
			Function EditItem(Index: sInt; NewCaption: AnsiString): Boolean;

			Function GetSelectionIndex: sInt;
			Function GetSelectionKey: Char;
			Procedure SetSelection(Index: sInt);
			Procedure SetSelection(Key: Char);
			Procedure SelectPrevious();
			Procedure SelectNext();

			Procedure SetFontScale(Scale: uInt);
			Procedure SetTop(NewTop: uInt);
			Procedure SetBottom(NewBottom: uInt);

			Procedure SetBackCallback(Clbk: TCallback);
			Procedure SetQuitCallback(Clbk: TCallback);

			Procedure Draw();
			Function ProcessEvent(ev: PSDL_Event):Char;
			Function ProcessControllerButtonEvent(ev: PSDL_Event):Char;
			Function ProcessKeyboardEvent(ev: PSDL_Event):Char;
			Function ProcessMouseEvent(ev: PSDL_Event):Char;

			Constructor Create();
			Constructor Create(Capacity: uInt);
			Destructor Destroy();
	end;

Procedure DrawTitle();
Procedure DrawSelection(Rect: PSDL_Rect; Colour: PSDL_Colour);

// FIXME: This should take the event as a parameter,
//        instead of implicitly using Shared.Ev
Function MouseInRect(Const Rect: TSDL_Rect):Boolean; Inline;


Implementation

Uses
	Assets, Colours, Controllers, Fonts, Images, MathUtils, Rendering, Shared,
	TouchControls;

Procedure TMenu.RecalculateOffsets();
Var
	TotalVerticalSpace: uInt;
	RowHeight: uInt;
Begin
	TotalVerticalSpace := Self.Bottom - Self.Top;
	RowHeight := Assets.Font^.CharH * Self.FontScale;

	Self.VertSpacing := (TotalVerticalSpace - (RowHeight * Self.Count)) div (Self.Count + 1);
	OffsetsAreDirty := False
End;

Procedure TMenu.SetItemCaption(Index: sInt; Caption: AnsiString);
Begin
	Self.Items[Index].Caption := Caption;
	Self.Items[Index].Width := (Fonts.GetTextWidth(Self.Items[Index].Caption, Assets.Font) * Self.FontScale) div Assets.Font^.Scale
End;

Function TMenu.AddItem(Key: Char; Caption: AnsiString; Colour: PSDL_Colour): sInt; Overload;
Begin
	Result := Self.AddItem(Key, Caption, Colour, NIL, NIL, NIL)
End;

Function TMenu.AddItem(
	Key: Char;
	Caption: AnsiString;
	Colour: PSDL_Colour;
	OnLeft, OnEnter, OnRight: TItemCallback
): sInt;
Begin
	Result := Self.Count;
	If (Self.Count = Length(Self.Items)) then SetLength(Self.Items, Self.Count+1);

	Self.Items[Self.Count].Key := Key;
	Self.Items[Self.Count].Colour := Colour;
	Self.Items[Self.Count].OnLeft := OnLeft;
	Self.Items[Self.Count].OnEnter := OnEnter;
	Self.Items[Self.Count].OnRight := OnRight;
	SetItemCaption(Self.Count, Caption);

	Self.OffsetsAreDirty := True;
	Self.Count += 1
End;

Function TMenu.EditItem(Index: sInt; NewCaption: AnsiString): Boolean;
Var
	OldWidth: uInt;
Begin
	If (Index < 0) or (Index >= Self.Count) then Exit(False);

	OldWidth := Self.Items[Index].Width;
	SetItemCaption(Index, NewCaption);
	Result := True
End;

Function TMenu.GetSelectionIndex: sInt;
Begin
	Result := Self.Selected
End;

Function TMenu.GetSelectionKey: Char;
Begin
	Result := Self.Items[Self.Selected].Key
End;

Procedure TMenu.SetSelection(Index: sInt);
Begin
	If(Index < 0) then
		Self.Selected := 0
	else if(Index >= Self.Count) then
		Self.Selected := (Self.Count - 1)
	else
		Self.Selected := Index
End;

Procedure TMenu.SetSelection(Key: Char);
Var
	Idx: sInt;
Begin
	For Idx := 0 to (Self.Count - 1) do
		If Key = Self.Items[Idx].Key then begin
			Self.Selected := Idx;
			Break
		end
End;

Procedure TMenu.SelectPrevious();
Begin
	If (Self.Selected = 0) then
		Self.Selected := (Self.Count - 1)
	else
		Self.Selected -= 1
End;

Procedure TMenu.SelectNext();
Begin
	Self.Selected := (Self.Selected + 1) mod Self.Count
End;

Procedure TMenu.SetFontScale(Scale: uInt);
Var
	Idx: sInt;
Begin
	If (Scale = 0) or (Scale = Self.FontScale) then Exit();

	For Idx := 0 to (Self.Count - 1) do
		Self.Items[Idx].Width := (Self.Items[Idx].Width div Self.FontScale) * Scale;

	Self.FontScale := Scale;
	Self.OffsetsAreDirty := True
End;

Procedure TMenu.SetTop(NewTop: uInt);
Begin
	If (NewTop <> Self.Top) then begin
		Self.Top := NewTop;
		Self.OffsetsAreDirty := True
	end
End;

Procedure TMenu.SetBottom(NewBottom: uInt);
Begin
	If (NewBottom <> Self.Bottom) then begin
		Self.Bottom := NewBottom;
		Self.OffsetsAreDirty := True
	end
End;

Procedure TMenu.SetBackCallback(Clbk: TCallback);
Begin
	Self.OnBack := Clbk
End;

Procedure TMenu.SetQuitCallback(Clbk: TCallback);
Begin
	Self.OnQuit := Clbk
End;

Procedure TMenu.Draw();
Var
	Idx: sInt;
	XPos, YPos, RowHeight: uInt;
	SelRect: TSDL_Rect;
Begin
	If (Self.OffsetsAreDirty) then Self.RecalculateOffsets();

	YPos := Self.Top + Self.VertSpacing;
	RowHeight := Assets.Font^.CharH * Self.FontScale;

	Font^.Scale := Self.FontScale;
	For Idx := 0 to (Self.Count - 1) do begin
		XPos := (RESOL_W - Self.Items[Idx].Width) div 2;

		Fonts.PrintText(Self.Items[Idx].Caption, Assets.Font, XPos, YPos, ALIGN_LEFT, ALIGN_TOP, Self.Items[Idx].Colour);

		If (Idx = Self.Selected) then begin
			SelRect.X := XPos;
			SelRect.Y := YPos;
			SelRect.W := Self.Items[Idx].Width;
			SelRect.H := RowHeight;
			DrawSelection(@SelRect, Self.Items[Idx].Colour)
		end;

		YPos += Self.VertSpacing + RowHeight
	end
End;

Procedure OnLeftCallback(Var It: TMenu.TMenuItem); Inline;
Begin
	If(It.OnLeft <> NIL) then It.OnLeft(It.Key)
End;

Procedure OnEnterCallback(Var It: TMenu.TMenuItem); Inline;
Begin
	If(It.OnEnter <> NIL) then It.OnEnter(It.Key)
End;

Procedure OnRightCallback(Var It: TMenu.TMenuItem); Inline;
Begin
	If(It.OnRight <> NIL) then It.OnRight(It.Key)
End;

Function TMenu.ProcessControllerButtonEvent(ev: PSDL_Event): Char;
Begin
	Controllers.SetLastUsedID(Ev^.cButton.Which);

	If (Ev^.cButton.Button = SDL_CONTROLLER_BUTTON_START) then begin
		OnEnterCallback(Self.Items[Self.Selected]);
		Result := Self.Items[Self.Selected].Key
	end else if (Ev^.cButton.Button = SDL_CONTROLLER_BUTTON_BACK) then begin
		If(Self.OnBack <> NIL) then Self.OnBack();
		Result := CHOICE_BACK
	end else begin
		If (Ev^.cButton.Button = SDL_CONTROLLER_BUTTON_DPAD_UP) then
			Self.SelectPrevious()
		else if (Ev^.cButton.Button = SDL_CONTROLLER_BUTTON_DPAD_DOWN) then
			Self.SelectNext()
		else if (Ev^.cButton.Button = SDL_CONTROLLER_BUTTON_DPAD_LEFT) then
			OnLeftCallback(Self.Items[Self.Selected])
		else if (Ev^.cButton.Button = SDL_CONTROLLER_BUTTON_DPAD_RIGHT) then
			OnRightCallback(Self.Items[Self.Selected]);

		Result := CHOICE_NONE
	end
End;

Function TMenu.ProcessKeyboardEvent(ev: PSDL_Event): Char;
Begin
	If (Ev^.Key.Keysym.Sym = SDLK_Return) or (Ev^.Key.Keysym.Sym = SDLK_Space) then begin
		OnEnterCallback(Self.Items[Self.Selected]);
		Result := Self.Items[Self.Selected].Key;
	end else if (Ev^.Key.Keysym.Sym = SDLK_Escape) or (Ev^.Key.Keysym.Sym = SDLK_AC_Back) then begin
		If(Self.OnBack <> NIL) then Self.OnBack();
		Result := CHOICE_BACK
	end else begin
		If (Ev^.Key.Keysym.Sym = SDLK_UP) then
			Self.SelectPrevious()
		else if (Ev^.Key.Keysym.Sym = SDLK_DOWN) then
			Self.SelectNext()
		else if (Ev^.Key.Keysym.Sym = SDLK_LEFT) then
			OnLeftCallback(Self.Items[Self.Selected])
		else if (Ev^.Key.Keysym.Sym = SDLK_RIGHT) then
			OnRightCallback(Self.Items[Self.Selected]);

		Result := CHOICE_NONE
	end
End;

Function TMenu.ProcessMouseEvent(ev: PSDL_Event): Char;
Var
	Idx: sInt;
	YPos, RowHeight: uInt;
Begin
	If (Self.OffsetsAreDirty) then Self.RecalculateOffsets();

	YPos := Self.Top + Self.VertSpacing;
	RowHeight := Assets.Font^.CharH * Self.FontScale;

	Idx := (Ev^.Button.Y - YPos) div (RowHeight + VertSpacing);
	If (Idx >= 0) and (Idx < Self.Count) then begin
		YPos := Ev^.Button.Y - YPos - (Idx * (RowHeight + VertSpacing));
		If (YPos < RowHeight) then begin
			OnEnterCallback(Self.Items[Idx]);
			Exit(Self.Items[Idx].Key)
		end
	end;

	Result := CHOICE_NONE
End;

Function TMenu.ProcessEvent(ev: PSDL_Event): Char;
Begin
	If (Ev^.Type_ = SDL_QuitEv) then begin
		If(Self.OnQuit <> NIL) then Self.OnQuit();
		Exit(CHOICE_QUIT)
	end;
	If (Ev^.Type_ = SDL_KeyDown) then Exit(Self.ProcessKeyboardEvent(ev));
	If (Ev^.Type_ = SDL_ControllerButtonDown) then Exit(Self.ProcessControllerButtonEvent(ev));
	If (Ev^.Type_ = SDL_MouseButtonDown) then begin
		TranslateMouseEventCoords(ev);
		Exit(Self.ProcessMouseEvent(ev))
	end;

	If (Ev^.Type_ = SDL_FingerUp) or (Ev^.Type_ = SDL_FingerDown) or (Ev^.Type_ = SDL_FingerMotion) then begin
		TouchControls.HandleEvent(Ev)
	end else
	If (Ev^.Type_ = SDL_ControllerDeviceAdded) or (Ev^.Type_ = SDL_ControllerDeviceRemoved) then begin
		Controllers.HandleDeviceEvent(Ev)
	end else
	If (Ev^.Type_ = SDL_JoyBatteryUpdated) then begin
		Controllers.HandleBatteryEvent(Ev)
	end else
	If (Ev^.Type_ = SDL_WindowEvent) and (Ev^.Window.Event = SDL_WINDOWEVENT_RESIZED) then
		Rendering.HandleWindowResizedEvent(Ev);

	Result := CHOICE_NONE
End;

Constructor TMenu.Create();
Begin
	Self.Create(0)
end;

Constructor TMenu.Create(Capacity: uInt);
Begin
	SetLength(Self.Items, Capacity);
	Self.Count := 0;
	Self.Selected := 0;
	Self.OnBack := NIL;
	Self.OnQuit := NIL;
	Self.FontScale := 1;
	Self.Top := TitleGfx^.H;
	Self.Bottom := RESOL_H;
	Self.OffsetsAreDirty := True
End;

Destructor TMenu.Destroy();
Begin
	SetLength(Self.Items, 0)
End;

Procedure DrawTitle();
Const
	VersionText = 'V.' + GAMEVERS
		{$IFDEF LD25_DEBUG} + ' // DEBUG @ ' + {$INCLUDE %DATE%} + ', ' + {$INCLUDE %TIME%}{$ENDIF}
	;
Var
	Dst: TSDL_Rect;
Begin
	Dst.X := 0; Dst.Y := 0;
	Dst.W := TitleGfx^.W; Dst.H := TitleGfx^.H;
	DrawImage(TitleGfx, NIL, @Dst, NIL);

	Font^.Scale := 1;
	PrintText(VersionText, Assets.Font, (RESOL_W div 2), 82, ALIGN_CENTRE, ALIGN_MIDDLE, @WhiteColour)
End;

Procedure DrawSelection(Rect: PSDL_Rect; Colour: PSDL_Colour);
Const
	Xoffset = 4;
	Yoffset = 2;
Var
	x1, x2, y1, y2: sInt;
Begin
	x1 := Rect^.X - Xoffset;
	x2 := Rect^.X + Rect^.W + Xoffset - 1;
	y1 := Rect^.Y - Yoffset;
	y2 := Rect^.Y + Rect^.H + Yoffset - 1;

	If (Colour <> NIL) then SDL_SetRenderDrawColor(Renderer, Colour^.R, Colour^.G, Colour^.B, 255);

	SDL_RenderDrawLine(Renderer, x1, y1, x2, y1);
	SDL_RenderDrawLine(Renderer, x1, y2, x2, y2)
End;

Function MouseInRect(Const Rect: TSDL_Rect):Boolean; Inline;
Begin
	Result := Overlap(Rect.X, Rect.Y, Rect.W, Rect.H, Ev.Button.X, Ev.Button.Y, 1, 1)
End;

end.
