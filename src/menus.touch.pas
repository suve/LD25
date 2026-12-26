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
	TOUCHY_MARGIN = 64;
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

Var
	YPos: sInt;
	Menu: TMenu;
	Finished, SaveChanges: Boolean;
Begin
	(*
	 * Pre-calculate positions for some UI elements.
	 * The X coordinate is set by OnStateChanged().
	 *
	 * Would be great if we could do this at compile time.
	 *)
	YPos := RESOL_H - (WHEEL_SIZE * 5 div 4);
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

	Menu.Create(3);
	Menu.SetFontScale(2);
	Menu.AddItem('D', 'DISABLED', @MenuActiveColour);
	Menu.AddItem('R', 'MOVE / FIRE', @MenuActiveColour);
	Menu.AddItem('L', 'FIRE / MOVE', @MenuActiveColour);
	Menu.SetTop(TitleGfx^.H + Font^.CharH * 2);
	Menu.SetBottom(WheelRect.Y);

	State := TouchControls.GetState();
	Case State of
		TCS_RIGHT_HANDED: Menu.SetSelection('R');
		TCS_LEFT_HANDED: Menu.SetSelection('L');
	end;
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

		Menu.Draw();
		Rendering.FinishFrame();

		AdvanceTime();
		UpdateMenuColours();

		StateChanged := False;
		While (SDL_PollEvent(@Ev)>0) do begin
			Case Menu.ProcessEvent(@Ev) of
				CHOICE_QUIT: begin
					Shutdown:=True; Finished := True
				end;
				CHOICE_BACK: begin
					Finished := True; SaveChanges := True
				end;
				'D': begin
					State := TCS_DISABLED;
					StateChanged := True
				end;
				'R': begin
					State := TCS_RIGHT_HANDED;
					StateChanged := True
				end;
				'L': begin
					State := TCS_LEFT_HANDED;
					StateChanged := True
				end
			end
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
