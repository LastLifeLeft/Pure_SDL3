; ---------------------------------------------------------------------------
;   Smoke test #27 - Surface (SDL_surface.h).
;
;   Pipeline:
;     1. Create a 64x64 RGBA8888 surface in CPU memory and fill it with a
;        colorful circle on a magenta background using WriteSurfacePixel.
;     2. Set magenta as the surface's color key -> blits skip those pixels.
;     3. Create a 400x300 backing surface, fill it with a dark teal, and
;        blit the sprite onto it 12 times in a procedural pattern using
;        BlitSurface.
;     4. SaveBMP the backing surface to disk (next to the .exe).
;     5. CreateTextureFromSurface (Renderer bridge) and display the result
;        in a window. Press S to re-save (proves Surface mutation still works).
;
;   Exercises: CreateSurface, MapSurfaceRGB, WriteSurfacePixel, MustLockSurface,
;              SetSurfaceColorKey, FillSurfaceRect, BlitSurface, SaveBMP,
;              CreateTextureFromSurface (bridges Surface -> GPU).
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    MessageRequester("Pure_SDL3", "Failed to load SDL3.dll") : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_VIDEO)
    MessageRequester("Pure_SDL3", "SDL_Init failed: " + SDL3::GetError()) : End
EndIf

; ---- Window + Renderer ---------------------------------------------------
Define *Win = SDL3::CreateWindow("Pure_SDL3 Surface demo  [S] resave  [Esc] quit", 800, 600, SDL3::#SDL_WINDOW_RESIZABLE)
Define *Ren = SDL3::CreateRenderer(*Win, "")
If *Ren = 0
    MessageRequester("Pure_SDL3", "CreateRenderer failed: " + SDL3::GetError()) : End
EndIf

; ---- 1) Build the 64x64 sprite ------------------------------------------
Define SpriteSize = 64
Define *Sprite.SDL3::SDL_Surface = SDL3::CreateSurface(SpriteSize, SpriteSize, SDL3::#SDL_PIXELFORMAT_RGBA8888)
If *Sprite = 0
    MessageRequester("Pure_SDL3", "CreateSurface(sprite) failed: " + SDL3::GetError()) : End
EndIf

If SDL3::MustLockSurface(*Sprite)
    SDL3::LockSurface(*Sprite)
EndIf

Define Cx.f = SpriteSize / 2.0
Define Cy.f = SpriteSize / 2.0
Define R.f  = SpriteSize / 2.0 - 1
Define Px, Py
For Py = 0 To SpriteSize - 1
    For Px = 0 To SpriteSize - 1
        Define DX.f = Px - Cx
        Define DY.f = Py - Cy
        Define Dist.f = Sqr(DX * DX + DY * DY)
        If Dist <= R
            ; rainbow gradient by angle, intensity by distance
            Define Angle.f = ATan2(DY, DX)               ; -PI..+PI
            Define Hue.f = (Angle + #PI) / (2.0 * #PI)   ; 0..1
            Define Bright.f = 1.0 - Dist / R              ; 1.0 center -> 0.0 edge
            Define Rc.a = (Sin(Hue * 6.28) * 0.5 + 0.5) * 255 * Bright
            Define Gc.a = (Sin((Hue + 0.33) * 6.28) * 0.5 + 0.5) * 255 * Bright
            Define Bc.a = (Sin((Hue + 0.66) * 6.28) * 0.5 + 0.5) * 255 * Bright
            SDL3::WriteSurfacePixel(*Sprite, Px, Py, Rc, Gc, Bc, 255)
        Else
            ; magenta background (color key)
            SDL3::WriteSurfacePixel(*Sprite, Px, Py, 255, 0, 255, 255)
        EndIf
    Next
Next

If SDL3::MustLockSurface(*Sprite)
    SDL3::UnlockSurface(*Sprite)
EndIf

; Magenta as transparent color (must be a mapped Uint32 in the sprite's format).
Define MagentaKey.l = SDL3::MapSurfaceRGB(*Sprite, 255, 0, 255)
SDL3::SetSurfaceColorKey(*Sprite, #True, MagentaKey)

; ---- 2) Backing surface + blits -----------------------------------------
Define BackW = 400
Define BackH = 300
Define *Back.SDL3::SDL_Surface = SDL3::CreateSurface(BackW, BackH, SDL3::#SDL_PIXELFORMAT_RGBA8888)
If *Back = 0
    MessageRequester("Pure_SDL3", "CreateSurface(back) failed: " + SDL3::GetError()) : End
EndIf

; Dark teal background.
Define BgColor.l = SDL3::MapSurfaceRGB(*Back, 18, 38, 50)
Define BackRect.SDL3::SDL_Rect
BackRect\x = 0 : BackRect\y = 0 : BackRect\w = BackW : BackRect\h = BackH
SDL3::FillSurfaceRect(*Back, @BackRect, BgColor)

; Blit the sprite onto the backing in a procedural pattern.
Procedure BlitSpriteAt(*Sprite, *Back, X.l, Y.l, SpriteSize.l)
    Protected DstRect.SDL3::SDL_Rect
    DstRect\x = X
    DstRect\y = Y
    DstRect\w = SpriteSize
    DstRect\h = SpriteSize
    SDL3::BlitSurface(*Sprite, 0, *Back, @DstRect)
EndProcedure

Define i, x, y
For i = 0 To 11
    Define Angle2.f = i * (2.0 * #PI / 12.0)
    x = BackW / 2 + 100 * Cos(Angle2) - SpriteSize / 2
    y = BackH / 2 + 70 * Sin(Angle2) - SpriteSize / 2
    BlitSpriteAt(*Sprite, *Back, x, y, SpriteSize)
Next

; ---- 3) Save the result to BMP ------------------------------------------
Procedure DoSave(*Back, OutPath.s)
    If SDL3::SaveBMP(*Back, OutPath)
        Debug "Saved BMP to " + OutPath
    Else
        Debug "SaveBMP failed: " + SDL3::GetError()
    EndIf
EndProcedure

Define OutPath.s = GetPathPart(ProgramFilename()) + "surface_demo.bmp"
DoSave(*Back, OutPath)

; ---- 4) Upload to GPU + display loop ------------------------------------
Define *Tex = SDL3::CreateTextureFromSurface(*Ren, *Back)
If *Tex = 0
    MessageRequester("Pure_SDL3", "CreateTextureFromSurface failed: " + SDL3::GetError()) : End
EndIf
SDL3::SetTextureScaleMode(*Tex, SDL3::#SDL_SCALEMODE_NEAREST)

Define Event.SDL3::SDL_Event
Define Running.b = #True
While Running
    While SDL3::PollEvent(@Event)
        Select Event\type
            Case SDL3::#SDL_EVENT_QUIT, SDL3::#SDL_EVENT_WINDOW_CLOSE_REQUESTED
                Running = #False
            Case SDL3::#SDL_EVENT_KEY_DOWN
                Select Event\key\scancode
                    Case SDL3::#SDL_SCANCODE_ESCAPE
                        Running = #False
                    Case SDL3::#SDL_SCANCODE_S
                        DoSave(*Back, OutPath)
                EndSelect
        EndSelect
    Wend

    SDL3::SetRenderDrawColor(*Ren, 8, 8, 16, 255)
    SDL3::RenderClear(*Ren)

    Define WinW.l, WinH.l
    SDL3::GetWindowSizeInPixels(*Win, @WinW, @WinH)

    ; Centered, integer-scaled (whichever fits)
    Define ScaleX = WinW / BackW : Define ScaleY = WinH / BackH
    Define Scale.l = ScaleX
    If ScaleY < ScaleX : Scale = ScaleY : EndIf
    If Scale < 1       : Scale = 1     : EndIf

    Define DrawW = BackW * Scale
    Define DrawH = BackH * Scale
    Define DR.SDL3::SDL_FRect
    DR\x = (WinW - DrawW) / 2
    DR\y = (WinH - DrawH) / 2
    DR\w = DrawW
    DR\h = DrawH
    SDL3::RenderTexture(*Ren, *Tex, 0, @DR)
    SDL3::RenderPresent(*Ren)
Wend

SDL3::DestroyTexture(*Tex)
SDL3::DestroySurface(*Back)
SDL3::DestroySurface(*Sprite)
SDL3::DestroyRenderer(*Ren)
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
