(*
 * colorful - simple 2D sideview shooter
 * Copyright (C) 2017-2027 suve (a.k.a. Artur Frenszek-Iwicki)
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
Unit Menus.Donate;

{$INCLUDE defines.inc}

Interface

Procedure DonateScreen();


Implementation

Uses
	SDL2,
	Assets, Colours, Fonts, Menus, Rendering, Shared, Timekeeping;

Procedure PrintMenuText(Const Text:AnsiString; Const X, Y:sInt; Const AlignX: THorizontalAlign; Const Colour: PSDL_Colour; Out Rect: TSDL_Rect);
Var
	W, H: sInt;
Begin
	PrintText(Text, Assets.Font, X, Y, AlignX, ALIGN_TOP, Colour);

	Fonts.GetTextSize(Text, Assets.Font, W, H);
	Rect.W := W; Rect.H := H;

	Rect.Y := Y;
	Case (AlignX) of
		ALIGN_LEFT:   Rect.X := X;
		ALIGN_CENTRE: Rect.X := X - (Rect.W div 2);
		ALIGN_RIGHT:  Rect.X := X - Rect.W;
	end
End;

Type
	TDonationChoice = (
		DC_NONE,
		DC_GITHUB,
		DC_LIBERAPAY,
		DC_UNDECIDED
	);

Procedure DonateScreen();
Const
	GitHubText    = 'GITHUB SPONSORS';
	LiberapayText = 'LIBERAPAY';

	GitHubLink = 'GITHUB.COM/SPONSORS/SUVE';
	GitHubURL: PChar = 'https://github.com/sponsors/suve';

	LiberapayLink = 'LIBERAPAY.COM/SUVE';
	LiberapayURL: PChar = 'https://liberapay.com/suve';
Var
	XPos, YPos: sInt;
	GitHubRect, LiberaPayRect: TSDL_Rect;
	Choice: TDonationChoice;
	Menu: TMenu;

	Procedure OnSelect(Key: Char);
	Begin
		Case Key of
			'G': Choice := DC_GITHUB;
			'L': Choice := DC_LIBERAPAY;
			else Choice := DC_NONE
		end
	End;

	Procedure OnBack();
	Begin
		Choice := DC_NONE
	End;

	Procedure OnQuit();
	Begin
		Choice := DC_NONE;
		Shared.Shutdown := True
	End;

Begin
	Font^.Scale := 2;
	XPos := RESOL_W div 2;

	Menu.Create(2);
	Menu.AddItem('G', '', @MenuActiveColour, NIL, @OnSelect, NIL);
	Menu.AddItem('L', '', @MenuActiveColour, NIL, @OnSelect, NIL);
	Menu.SetBackCallback(@OnBack);
	Menu.SetQuitCallback(@OnQuit);

	Choice := DC_UNDECIDED;
	Repeat
		Rendering.BeginFrame();
		DrawTitle();

		Font^.Scale := 2;
		YPos:=TitleGfx^.H;
		PrintText('IF YOU LIKE THE GAME', Font,(RESOL_W div 2),YPos,ALIGN_CENTRE,ALIGN_TOP,NIL);
		YPos += Font^.CharH * 3;
		PrintText('YOU CAN DONATE VIA:', Font,(RESOL_W div 2),YPos,ALIGN_CENTRE,ALIGN_TOP,NIL);

		YPos += Font^.CharH * 6;
		PrintMenuText(GitHubText, XPos, YPos, ALIGN_CENTRE, @MenuActiveColour, GitHubRect);

		YPos += Font^.CharH * 7;
		PrintMenuText(LiberapayText, XPos, YPos, ALIGN_CENTRE, @MenuActiveColour, LiberaPayRect);

		YPos += Font^.CharH * 7;
		PrintText('THANKS!', Font,(RESOL_W div 2),YPos,ALIGN_CENTRE,ALIGN_TOP, @WhiteColour);

		Font^.Scale := 1;
		YPos := GitHubRect.Y + GitHubRect.H + (Font^.CharH div 2);
		PrintText(GitHubLink, Font, (RESOL_W div 2), YPos, ALIGN_CENTRE, ALIGN_TOP, @MenuActiveColour);
		YPos := LiberaPayRect.Y + LiberaPayRect.H + (Font^.CharH div 2);
		PrintText(LiberapayLink, Font, (RESOL_W div 2), YPos, ALIGN_CENTRE, ALIGN_TOP, @MenuActiveColour);

		// TODO: Calculate this in a less confusing way
		GitHubRect.H += (Font^.CharH * 3) div 2;
		LiberaPayRect.H += (Font^.CharH * 3) div 2;

		If (Menu.GetSelectionKey = 'L') then
			Menus.DrawSelection(@LiberaPayRect, @MenuActiveColour)
		else
			Menus.DrawSelection(@GitHubRect, @MenuActiveColour);

		Rendering.FinishFrame();

		AdvanceTime();
		UpdateMenuColours();

		While (SDL_PollEvent(@Ev)>0) do begin
			// Since we are using an invisible menu, we need to handle mouse buttons manually
			If (Ev.Type_ = SDL_MouseButtonDown) then begin
				TranslateMouseEventCoords(@Ev);
				If(MouseInRect(GitHubRect)) then Choice := DC_GITHUB else
				If(MouseInRect(LiberaPayRect)) then Choice := DC_LIBERAPAY else
			end else
				Menu.ProcessEvent(@Ev)
		end
	until (Choice <> DC_UNDECIDED) or (Shutdown);

	Case Choice of
		DC_GITHUB: SDL_OpenURL(GithubURL);
		DC_LIBERAPAY: SDL_OpenURL(LiberapayURL);
	end;
	Menu.Destroy()
End;

End.
