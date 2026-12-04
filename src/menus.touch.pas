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
	WHEEL_SIZE = 60;
	SHOOT_BTN_SIZE = 16;
	TOUCHY_MARGIN = 36;
Var
	TouchControlsSwap, TouchControlsSwapChanged: Boolean;
	WheelRect, ShootLeftBtn, ShootRightBtn: TSDL_Rect;
	MovementWheel: Array[0..8] of TSDL_Point;
	SwapButton: TSDL_Rect;

	Procedure OnTouchControlsSwapChanged();
	Var
		pt: sInt;
	Begin
		If(Not TouchControlsSwap) then begin
			WheelRect.X := SwapButton.X - TOUCHY_MARGIN - (WHEEL_SIZE div 2);
			ShootLeftBtn.X := SwapButton.X + SwapButton.W + TOUCHY_MARGIN - (SHOOT_BTN_SIZE div 2)
		end else begin
			ShootLeftBtn.X := SwapButton.X - TOUCHY_MARGIN - (SHOOT_BTN_SIZE div 2);
			WheelRect.X := SwapButton.X + SwapButton.W + TOUCHY_MARGIN - (WHEEL_SIZE div 2)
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

Var
	Finished, SaveChanges: Boolean;
	Idx: uInt;
	YPos: sInt;
Begin
	(*
	 * Pre-calculate positions for some UI elements.
	 * The X coordinate is set by OnTouchControlsSwapChanged().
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
	With SwapButton do begin
		W := GetTextWidth('SWAP', Font);
		H := GetTextHeight('SWAP', Font);
		X := (RESOL_W - W) div 2;
		Y := WheelRect.Y + ((WHEEL_SIZE - H) div 2)
	end;

	(* Get current settings and store in helper vars. *)
	TouchControlsSwap := Rendering.SwapTouchControls;
	OnTouchControlsSwapChanged();

	Finished := False;
	SaveChanges := False;
	Repeat
		Rendering.BeginFrame();
		DrawTitle();

		Font^.Scale := 2;
		YPos := WheelRect.Y - ((Font^.CharH + Font^.SpacingY) * Font^.Scale);
		PrintText('TOUCH CONTROLS', Font, (RESOL_W div 2), YPos, ALIGN_CENTRE, ALIGN_TOP, @WhiteColour);

		SDL_SetRenderDrawColor(Renderer, 191, 191, 191, 255);
		SDL_RenderDrawLines(Renderer, MovementWheel, 9);
		SDL_RenderDrawRect(Renderer, @ShootLeftBtn);
		SDL_RenderDrawRect(Renderer, @ShootRightBtn);

		PrintText('<', Font, ShootLeftBtn.X + (SHOOT_BTN_SIZE div 2), ShootLeftBtn.Y + (SHOOT_BTN_SIZE div 2), ALIGN_CENTRE, ALIGN_MIDDLE, @GreyColour);
		PrintText('>', Font, ShootRightBtn.X + (SHOOT_BTN_SIZE div 2), ShootRightBtn.Y + (SHOOT_BTN_SIZE div 2), ALIGN_CENTRE, ALIGN_MIDDLE, @GreyColour);
		Font^.Scale := 1;
		PrintText(['MOVEMENT', 'WHEEL'], Font, WheelRect.X + (WHEEL_SIZE div 2), WheelRect.Y + (WHEEL_SIZE div 2), ALIGN_CENTRE, ALIGN_MIDDLE, @GreyColour);

		Font^.Scale := 2;
		PrintText('SWAP', Font, SwapButton.X, SwapButton.Y, ALIGN_LEFT, ALIGN_TOP, @MenuActiveColour);

		Rendering.FinishFrame();

		AdvanceTime();
		UpdateMenuColours();

		TouchControlsSwapChanged := False;
		While (SDL_PollEvent(@Ev)>0) do begin
			If (Ev.Type_ = SDL_QuitEv) then begin
				Shutdown:=True; Finished := True
			end else
			If (Ev.Type_ = SDL_KeyDown) then Case Ev.Key.Keysym.Sym of
				SDLK_Escape, SDLK_AC_BACK: begin
					Finished := True; SaveChanges := True
				end;
				SDLK_Space, SDLK_Return: begin
					TouchControlsSwap := (Not TouchControlsSwap);
					TouchControlsSwapChanged := True
				end;
			end else
			If (Ev.Type_ = SDL_ControllerButtonDown) then Case Ev.cButton.Button of
				SDL_CONTROLLER_BUTTON_BACK: begin
					Finished := True; SaveChanges := True
				end;
				SDL_CONTROLLER_BUTTON_START: begin
					TouchControlsSwap := (Not TouchControlsSwap);
					TouchControlsSwapChanged := True
				end;
			end else
			If (Ev.Type_ = SDL_MouseButtonDown) then begin
				TranslateMouseEventCoords(@Ev);
				If MouseInRect(SwapButton) then begin
					TouchControlsSwap := (Not TouchControlsSwap);
					TouchControlsSwapChanged := True
				end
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

		If (TouchControlsSwapChanged) then OnTouchControlsSwapChanged()
	Until Finished;

	If(SaveChanges) then begin
		Rendering.SwapTouchControls := TouchControlsSwap;
		// Call the resize handler to trigger touch controls positioning code
		Rendering.HandleWindowResizedEvent(NIL);
	end
End;

End.
