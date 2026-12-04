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
Unit Menus.Audio;

{$INCLUDE defines.inc}

Interface

Procedure AudioSettingsMenu();


Implementation

Uses
	SDL2,
	Assets, Colours, Controllers, Fonts, Menus, Rendering, Shared, Timekeeping
	{$IFDEF LD25_MOBILE}, TouchControls {$ENDIF}
;

Procedure AudioSettingsMenu();
Const
	VOLUME_BTN_SIZE = 16;

	VOLUME_BAR_CHUNK = 32;
	VOLUME_BAR_GAP = 4;
	VOLUME_BAR_WIDTH = (VOL_LEVEL_MAX * VOLUME_BAR_CHUNK) + ((VOL_LEVEL_MAX - 2) * VOLUME_BAR_GAP) + VOLUME_BTN_SIZE;

	VOLUME_DOWN_XPOS = (RESOL_W - VOLUME_BAR_WIDTH - VOLUME_BTN_SIZE) div 2;
	VOLUME_UP_XPOS = (RESOL_W + VOLUME_BAR_WIDTH + VOLUME_BTN_SIZE) div 2;
Var
	Volume: TVolLevel;
	VolumeText: AnsiString;
	VolumeChanged: Boolean;

	BarChunk: Array[1..VOL_LEVEL_MAX] of TSDL_Rect;
	VolDownPos, VolUpPos, VolMutePos: TSDL_Rect;
	VolDownColour, VolUpColour: PSDL_Colour;

	Procedure OnVolumeChanged();
	Begin
		If(Volume = 0) then VolDownColour := @MenuInactiveColour else VolDownColour := @MenuActiveColour;
		If(Volume = VOL_LEVEL_MAX) then VolUpColour := @MenuInactiveColour else VolUpColour := @MenuActiveColour;
		VolumeText := IntToStr(Volume)
	End;

	Procedure VolumeDown();
	Begin
		If(Volume <= 0) then Exit;

		Volume -= 1;
		VolumeChanged := True
	End;

	Procedure VolumeUp();
	Begin
		If(Volume >= VOL_LEVEL_MAX) then Exit;

		Volume += 1;
		VolumeChanged := True
	End;

	Procedure VolumeMute();
	Begin
		Volume := 0;
		VolumeChanged := True
	End;
Var
	Finished, SaveChanges: Boolean;
	Idx: uInt;
	YPos: sInt;
Begin
	(*
	 * Pre-calculate positions for some UI elements.
	 * Would be great if we could do this at compile time.
	 *)
	YPos := TitleGfx^.H + ((Font^.CharH + Font^.SpacingY) * 3);
	For Idx := 1 to VOL_LEVEL_MAX do
		With BarChunk[Idx] do begin
			X := ((RESOL_W - VOLUME_BAR_WIDTH) div 2) + ((Idx - 1) * (VOLUME_BAR_CHUNK + VOLUME_BAR_GAP));
			If(Idx > (VOL_LEVEL_MAX div 2)) then X += VOLUME_BTN_SIZE - VOLUME_BAR_GAP;

			Y := YPos;
			W := VOLUME_BAR_CHUNK;
			H := Font^.CharH
		end;
	With VolDownPos do begin
		X := VOLUME_DOWN_XPOS - (VOLUME_BTN_SIZE div 2);
		Y := YPos;
		W := VOLUME_BTN_SIZE;
		H := Font^.CharH
	end;
	With VolUpPos do begin
		X := VOLUME_UP_XPOS - (VOLUME_BTN_SIZE div 2);
		Y := YPos;
		W := VOLUME_BTN_SIZE;
		H := Font^.CharH
	end;
	With VolMutePos do begin
		X := (RESOL_W - VOLUME_BTN_SIZE) div 2;
		Y := YPos;
		W := VOLUME_BTN_SIZE;
		H := Font^.CharH
	end;

	(* Get current settings and store in helper vars. *)
	Volume := GetVol();
	OnVolumeChanged();

	Finished := False;
	SaveChanges := False;
	Repeat
		Rendering.BeginFrame();
		DrawTitle();

		Font^.Scale := 2;

		(*
		 * "Sound" has 5 letters, and "volume" has 6. This makes the space between
		 * the words not align with the volume level text, which looks off - despite
		 * both texts being aligned to the centre of the screen!
		 * Hence, an extra space is added at the start of the text.
		 *)
		YPos := VolMutePos.Y - (((Font^.CharH + Font^.SpacingY) * Font^.Scale * 3) div 2);
		PrintText(' SOUND VOLUME', Font, (RESOL_W div 2), YPos, ALIGN_CENTRE, ALIGN_TOP, NIL);

		Font^.Scale := 1;
		PrintText(VolumeText, Font, (RESOL_W div 2), VolMutePos.Y, ALIGN_CENTRE, ALIGN_TOP, NIL);
		(*
		 * TODO: Think of some way to make it more obvious that these are touchable.
		 *)
		PrintText('-', Font, VOLUME_DOWN_XPOS, VolDownPos.Y, ALIGN_CENTRE, ALIGN_TOP, VolDownColour);
		PrintText('+', Font, VOLUME_UP_XPOS, VolUpPos.Y, ALIGN_CENTRE, ALIGN_TOP, VolUpColour);

		For Idx := 1 to VOL_LEVEL_MAX do
			If(Volume >= Idx) then
				DrawRectFilled(@BarChunk[Idx], @WhiteColour)
			else
				DrawRectFilled(@BarChunk[Idx], @GreyColour);

		Rendering.FinishFrame();

		AdvanceTime();
		UpdateMenuColours();

		VolumeChanged := False;
		While (SDL_PollEvent(@Ev)>0) do begin
			If (Ev.Type_ = SDL_QuitEv) then begin
				Shutdown:=True; Finished := True
			end else
			If (Ev.Type_ = SDL_KeyDown) then Case Ev.Key.Keysym.Sym of
				SDLK_Escape, SDLK_AC_BACK: begin
					Finished := True; SaveChanges := True
				end;
				SDLK_Space, SDLK_Return:
					VolumeMute();
				SDLK_LEFT:
					VolumeDown();
				SDLK_RIGHT:
					VolumeUp();
			end else
			If (Ev.Type_ = SDL_MouseButtonDown) then begin
				{$IFDEF LD25_MOBILE} TranslateMouseEventCoords(@Ev); {$ENDIF}
				If MouseInRect(VolDownPos) then VolumeDown()
				Else If MouseInRect(VolUpPos) then VolumeUp()
				Else If MouseInRect(VolMutePos) then VolumeMute()
				Else For Idx := 1 to VOL_LEVEL_MAX do
					If MouseInRect(BarChunk[Idx]) then begin
						Volume := TVolLevel(Idx);
						VolumeChanged := True;
						Break
					end
			end else
			If (Ev.Type_ = SDL_ControllerButtonDown) then Case Ev.cButton.Button of
				SDL_CONTROLLER_BUTTON_BACK: begin
					Finished := True; SaveChanges := True
				end;
				SDL_CONTROLLER_BUTTON_START:
					VolumeMute();
				SDL_CONTROLLER_BUTTON_DPAD_LEFT:
					VolumeDown();
				SDL_CONTROLLER_BUTTON_DPAD_RIGHT:
					VolumeUp();
			end else
			If (Ev.Type_ = SDL_ControllerDeviceAdded) or (Ev.Type_ = SDL_ControllerDeviceRemoved) then begin
				Controllers.HandleDeviceEvent(@Ev)
			end else
			If (Ev.Type_ = SDL_JoyBatteryUpdated) then begin
				Controllers.HandleBatteryEvent(@Ev)
			end else
			{$IFDEF LD25_MOBILE}
			If (Ev.Type_ = SDL_FingerUp) or (Ev.Type_ = SDL_FingerDown) or (Ev.Type_ = SDL_FingerMotion) then begin
				TouchControls.HandleEvent(@Ev)
			end else
			{$ENDIF}
			If (Ev.Type_ = SDL_WindowEvent) and (Ev.Window.Event = SDL_WINDOWEVENT_RESIZED) then
				HandleWindowResizedEvent(@Ev)
		end;

		If (VolumeChanged) then OnVolumeChanged();
	Until Finished;

	If(SaveChanges) then SetVol(Volume)
End;

End.
