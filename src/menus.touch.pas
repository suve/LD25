(*
 * colorful - simple 2D sideview shooter
 * Copyright (C) 2022-2026 suve (a.k.a. Artur Frenszek-Iwicki)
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
Unit Menus.Touch;

{$INCLUDE defines.inc}

Interface

Procedure TouchControlsMenu();


Implementation

Uses
	SDL2,
	Assets, Colours, Controllers, Fonts, MathUtils, Menus, Rendering, Shared,
	Timekeeping, TouchControls;

Procedure TouchControlsMenu();
Const
	WHEEL_SIZE = 72;
	SHOOT_BTN_SIZE = 24;
	TOUCHY_MARGIN = 112;
Var
	State, Cursor: TTouchControlState;
	StateChanged: Boolean;

	WheelRect, ShootLeftBtn, ShootRightBtn: TSDL_Rect;
	MovementWheel: Array[0..8] of TSDL_Point;

	Procedure OnStateChanged();
	Var
		pt: sInt;
	Begin
		If(State = TCS_DISABLED) then Exit;

		If(State = TCS_RIGHT_HANDED) then begin
			WheelRect.X := (RESOL_W div 2) - TOUCHY_MARGIN - (WHEEL_SIZE div 2);
			ShootLeftBtn.X := (RESOL_W div 2) + TOUCHY_MARGIN - (SHOOT_BTN_SIZE div 2)
		end else begin
			ShootLeftBtn.X := (RESOL_W div 2) - TOUCHY_MARGIN - (SHOOT_BTN_SIZE div 2);
			WheelRect.X := (RESOL_W div 2) + TOUCHY_MARGIN - (WHEEL_SIZE div 2)
		end;
		ShootRightBtn.X := ShootLeftBtn.X;

		For pt := 0 to 7 do begin
			MovementWheel[pt] := ProjectPoint(
				WheelRect.X + (WHEEL_SIZE div 2),
				WheelRect.Y + (WHEEL_SIZE div 2),
				WHEEL_SIZE div 2,
				0 - (Pi / 2) - (Pi / 8) + (Pi * pt / 4)
			)
		end;
		MovementWheel[8] := MovementWheel[0]
	End;

	Procedure CursorPrev();
	Begin
		If (Cursor = Low(TTouchControlState)) then
			Cursor := High(TTouchControlState)
		else
			Cursor := TTouchControlState(Ord(Cursor) - 1)
	End;

	Procedure CursorNext();
	Begin
		If (Cursor = High(TTouchControlState)) then
			Cursor := Low(TTouchControlState)
		else
			Cursor := TTouchControlState(Ord(Cursor) + 1)
	End;

	Procedure CursorActivate();
	Begin
		State := Cursor;
		StateChanged := True	
	End;

Const
	DISABLED_LABEL = 'DISABLED';
	RIGHT_HAND_LABEL = 'RIGHT-HANDED';
	LEFT_HAND_LABEL = 'LEFT-HANDED';

Var
	Finished, SaveChanges: Boolean;

	DisabledBtn, RightHandBtn, LeftHandBtn: TSDL_Rect;
	YPos, ButtonSpacing: sInt;
Begin
	(*
	 * Pre-calculate positions for some UI elements.
	 * The X coordinate is set by OnStateChanged().
	 *
	 * Would be great if we could do this at compile time.
	 *)
	YPos := TitleGfx^.H + ((Font^.CharH + Font^.SpacingY) * 4);
	With WheelRect do begin
		Y := YPos;
		W := WHEEL_SIZE;
		H := WHEEL_SIZE
	end;
	With ShootLeftBtn do begin
		Y := WheelRect.Y + ((WHEEL_SIZE - SHOOT_BTN_SIZE - SHOOT_BTN_SIZE) div 3);
		W := SHOOT_BTN_SIZE;
		H := SHOOT_BTN_SIZE
	end;
	With ShootRightBtn do begin
		Y := ShootLeftBtn.Y + SHOOT_BTN_SIZE + ((WHEEL_SIZE - SHOOT_BTN_SIZE - SHOOT_BTN_SIZE) div 3);
		W := SHOOT_BTN_SIZE;
		H := SHOOT_BTN_SIZE
	end;

	Font^.Scale := 2;
	ButtonSpacing := (WHEEL_SIZE - (Font^.CharH * Font^.Scale * 3)) div 4;

	YPos := WheelRect.Y + ButtonSpacing;
	With DisabledBtn do begin
		W := GetTextWidth(DISABLED_LABEL, Font);
		H := Font^.CharH * Font^.Scale;
		X := (RESOL_W - W) div 2;
		Y := YPos;
	end;

	YPos += (Font^.CharH * Font^.Scale) + ButtonSpacing;
	With RightHandBtn do begin
		W := GetTextWidth(RIGHT_HAND_LABEL, Font);
		H := Font^.CharH * Font^.Scale;
		X := (RESOL_W - W) div 2;
		Y := YPos;
	end;

	YPos += (Font^.CharH * Font^.Scale) + ButtonSpacing;
	With LeftHandBtn do begin
		W := GetTextWidth(LEFT_HAND_LABEL, Font);
		H := Font^.CharH * Font^.Scale;
		X := (RESOL_W - W) div 2;
		Y := YPos;
	end;

	State := TouchControls.GetState();
	OnStateChanged(); // Trigger re-positioning
	Cursor := State;

	Finished := False;
	SaveChanges := False;
	Repeat
		Rendering.BeginFrame();
		DrawTitle();

		Font^.Scale := 2;
		PrintText('TOUCH CONTROLS', Font, (RESOL_W div 2), TitleGfx^.H, ALIGN_CENTRE, ALIGN_TOP, @WhiteColour);

		If (State <> TCS_DISABLED) then begin
			SDL_SetRenderDrawColor(Renderer, 191, 191, 191, 255);
			SDL_RenderDrawLines(Renderer, MovementWheel, 9);
			SDL_RenderDrawRect(Renderer, @ShootLeftBtn);
			SDL_RenderDrawRect(Renderer, @ShootRightBtn);

			PrintText('<', Font, ShootLeftBtn.X + (SHOOT_BTN_SIZE div 2), ShootLeftBtn.Y + (SHOOT_BTN_SIZE div 2), ALIGN_CENTRE, ALIGN_MIDDLE, @GreyColour);
			PrintText('>', Font, ShootRightBtn.X + (SHOOT_BTN_SIZE div 2), ShootRightBtn.Y + (SHOOT_BTN_SIZE div 2), ALIGN_CENTRE, ALIGN_MIDDLE, @GreyColour);
			Font^.Scale := 1;
			PrintText(['MOVEMENT', 'WHEEL'], Font, WheelRect.X + (WHEEL_SIZE div 2), WheelRect.Y + (WHEEL_SIZE div 2), ALIGN_CENTRE, ALIGN_MIDDLE, @GreyColour);
		end;

		Font^.Scale := 2;
		PrintText(DISABLED_LABEL, Font, DisabledBtn.X, DisabledBtn.Y, ALIGN_LEFT, ALIGN_TOP, @MenuActiveColour);
		PrintText(RIGHT_HAND_LABEL, Font, RightHandBtn.X, RightHandBtn.Y, ALIGN_LEFT, ALIGN_TOP, @MenuActiveColour);
		PrintText(LEFT_HAND_LABEL, Font, LeftHandBtn.X, LeftHandBtn.Y, ALIGN_LEFT, ALIGN_TOP, @MenuActiveColour);

		Case Cursor of
			TCS_DISABLED:
				DrawSelection(@DisabledBtn, @MenuActiveColour);
			TCS_RIGHT_HANDED:
				DrawSelection(@RightHandBtn, @MenuActiveColour);
			TCS_LEFT_HANDED:
				DrawSelection(@LeftHandBtn, @MenuActiveColour);
		end;

		Rendering.FinishFrame();

		AdvanceTime();
		UpdateMenuColours();

		StateChanged := False;
		While (SDL_PollEvent(@Ev)>0) do begin
			If (Ev.Type_ = SDL_QuitEv) then begin
				Shutdown:=True; Finished := True
			end else
			If (Ev.Type_ = SDL_KeyDown) then Case Ev.Key.Keysym.Sym of
				SDLK_Escape, SDLK_AC_BACK: begin
					Finished := True; SaveChanges := True
				end;
				SDLK_Space, SDLK_Return:
					CursorActivate();
				SDLK_UP:
					CursorPrev();
				SDLK_DOWN:
					CursorNext();
			end else
			If (Ev.Type_ = SDL_ControllerButtonDown) then begin
				Case Ev.cButton.Button of
					SDL_CONTROLLER_BUTTON_BACK: begin
						Finished := True; SaveChanges := True
					end;
					SDL_CONTROLLER_BUTTON_START:
						CursorActivate();
					SDL_CONTROLLER_BUTTON_DPAD_UP:
						CursorPrev();
					SDL_CONTROLLER_BUTTON_DPAD_DOWN:
						CursorNext();
				end;
				Controllers.SetLastUsedID(Ev.cButton.Which)
			end else
			If (Ev.Type_ = SDL_MouseButtonDown) then begin
				TranslateMouseEventCoords(@Ev);
				If MouseInRect(DisabledBtn) then begin
					State := TCS_DISABLED;
					StateChanged := True
				end else
				If MouseInRect(RightHandBtn) then begin
					State := TCS_RIGHT_HANDED;
					StateChanged := True
				end else
				If MouseInRect(LeftHandBtn) then begin
					State := TCS_LEFT_HANDED;
					StateChanged := True
				end else
			end else
			If (Ev.Type_ = SDL_FingerUp) or (Ev.Type_ = SDL_FingerDown) or (Ev.Type_ = SDL_FingerMotion) then begin
				TouchControls.HandleEvent(@Ev)
			end else
			If (Ev.Type_ = SDL_ControllerDeviceAdded) or (Ev.Type_ = SDL_ControllerDeviceRemoved) then begin
				Controllers.HandleDeviceEvent(@Ev)
			end else
			If (Ev.Type_ = SDL_JoyBatteryUpdated) then begin
				Controllers.HandleBatteryEvent(@Ev)
			end else
			If (Ev.Type_ = SDL_WindowEvent) and (Ev.Window.Event = SDL_WINDOWEVENT_RESIZED) then
				HandleWindowResizedEvent(@Ev)
		end;

		If (StateChanged) then OnStateChanged()
	Until Finished;

	If(SaveChanges) then begin
		TouchControls.SetState(State);
		// Call the resize handler to trigger touch controls positioning code
		Rendering.HandleWindowResizedEvent(NIL);
	end
End;

End.
