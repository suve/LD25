(*
 * colorful - simple 2D sideview shooter
 * Copyright (C) 2012-2026 suve (a.k.a. Artur Frenszek-Iwicki)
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
Unit Menus.Settings;

{$INCLUDE defines.inc}

Interface

Function SettingsMenu(InitialChoice: Char): Char;


Implementation

Uses
	SDL2,
	Assets, Colours, Fonts, Menus, Rendering, Shared, Timekeeping;

Function SettingsMenu(InitialChoice: Char): Char;
Var
	Menu: TMenu;
	Choice: Char;
	YPos: sInt;
Begin
	Menu.Create(5);
	Menu.SetFontScale(2);
	Menu.AddItem('A', 'AUDIO', @MenuActiveColour);
	Menu.AddItem('C', 'COLOURS', @MenuActiveColour);
	Menu.AddItem('G', 'GAMEPADS', @MenuActiveColour);
	{$IFNDEF LD25_MOBILE}
		Menu.AddItem('K', 'KEY BINDINGS', @MenuActiveColour);
	{$ELSE}
		Menu.AddItem('T', 'TOUCH CONTROLS', @MenuActiveColour);
	{$ENDIF}

	Menu.SetSelection(InitialChoice);

	Result := CHOICE_NONE;
	While (Result = CHOICE_NONE) do begin
		Rendering.BeginFrame();
		DrawTitle();

		Font^.Scale := 2; YPos:=TitleGfx^.H;
		PrintText('SETTINGS', Font,(RESOL_W div 2),YPos,ALIGN_CENTRE,ALIGN_TOP,NIL);

		YPos += ((Font^.CharH * Font^.Scale) * 3) div 2;
		Menu.SetVerticalOffset(YPos);

		Menu.Draw();
		Rendering.FinishFrame();

		AdvanceTime();
		UpdateMenuColours();

		While (SDL_PollEvent(@Ev)>0) do begin
			Choice := Menu.ProcessEvent(@Ev);
			If (Choice <> CHOICE_NONE) then begin
				If (Choice = CHOICE_QUIT) then Shutdown := True;
				Result := Choice
			end
		end
	end;
	Menu.Destroy()
End;

End.
