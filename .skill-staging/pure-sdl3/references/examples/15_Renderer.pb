; ---------------------------------------------------------------------------
;   Smoke test #15 - Hardware-accelerated 2D Renderer.
;   Same idea as the surface demo, but using the modern Renderer pipeline:
;   vsync, alpha blending, a rotating procedural texture, debug text overlay.
;
;   Controls:
;     - Arrow keys: move the player rectangle
;     - SPACE:      cycle background colour
;     - V:          toggle vsync
;     - Esc:        quit
; ---------------------------------------------------------------------------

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

; --- Create window + renderer in one call ----------------------------------
Define *Win, *Renderer
If Not SDL3::CreateWindowAndRenderer("Pure_SDL3 Renderer Demo", 1024, 768,
                                     SDL3::#SDL_WINDOW_RESIZABLE,
                                     @*Win, @*Renderer)
    MessageRequester("Pure_SDL3", "CreateWindowAndRenderer failed: " + SDL3::GetError())
    SDL3::Quit() : End
EndIf

SDL3::SetRenderVSync(*Renderer, 1)   ; sync to display refresh

; Logical presentation - render content as if it's 800x600 regardless of window size.
; LETTERBOX preserves aspect ratio and fills the rest with the clear color.
SDL3::SetRenderLogicalPresentation(*Renderer, 800, 600, SDL3::#SDL_LOGICAL_PRESENTATION_LETTERBOX)

; --- Build a procedural 64x64 checkerboard texture --------------------------
Define TexSize.l = 64
Define *Texture = SDL3::TextureCreate(*Renderer,
                                      SDL3::#SDL_PIXELFORMAT_RGBA8888,
                                      SDL3::#SDL_TEXTUREACCESS_STATIC,
                                      TexSize, TexSize)
If *Texture
    Define *Pixels = AllocateMemory(TexSize * TexSize * 4)
    Define X, Y
    For Y = 0 To TexSize - 1
        For X = 0 To TexSize - 1
            ; 8x8 cells. Each cell either bright orange or dark teal.
            Define CellX = X / 8
            Define CellY = Y / 8
            Define IsBright = (CellX + CellY) & 1
            Define PixR, PixG, PixB
            If IsBright
                PixR = 240 : PixG = 140 : PixB = 40
            Else
                PixR = 30  : PixG = 80  : PixB = 90
            EndIf
            ; SDL_PIXELFORMAT_RGBA8888 is packed: high byte=R, then G, B, A
            Define *P = *Pixels + (Y * TexSize + X) * 4
            PokeB(*P + 0, PixR)
            PokeB(*P + 1, PixG)
            PokeB(*P + 2, PixB)
            PokeB(*P + 3, 255)
        Next
    Next
    SDL3::UpdateTexture(*Texture, 0, *Pixels, TexSize * 4)
    FreeMemory(*Pixels)
    SDL3::SetTextureScaleMode(*Texture, SDL3::#SDL_SCALEMODE_NEAREST)   ; pixel-art crisp
EndIf

; --- Game state ------------------------------------------------------------
Define PlayerX.f    = 350
Define PlayerY.f    = 250
Define PlayerSize.f = 80
Define PlayerSpeed.f = 5
Define Angle.d      = 0
Define BgIndex.l    = 0
Dim BgR.b(3) : Dim BgG.b(3) : Dim BgB.b(3)
BgR(0) = 25  : BgG(0) = 30  : BgB(0) = 60       ; deep blue
BgR(1) = 25  : BgG(1) = 60  : BgB(1) = 30       ; deep green
BgR(2) = 70  : BgG(2) = 25  : BgB(2) = 25       ; deep red
BgR(3) = 16  : BgG(3) = 16  : BgB(3) = 20       ; near black

Define FpsCounter.l = 0
Define FpsTimer.l   = ElapsedMilliseconds()
Define DisplayedFps.l = 0
Define VSyncOn.b    = #True

; --- Event loop ------------------------------------------------------------
Define Event.SDL3::SDL_Event
Define Running.b = #True

While Running

    While SDL3::PollEvent(@Event)
        ; Convert window-pixel coords inside events to renderer logical coords
        SDL3::ConvertEventToRenderCoordinates(*Renderer, @Event)

        Select Event\type
            Case SDL3::#SDL_EVENT_QUIT, SDL3::#SDL_EVENT_WINDOW_CLOSE_REQUESTED
                Running = #False
            Case SDL3::#SDL_EVENT_KEY_DOWN
                Select Event\key\scancode
                    Case SDL3::#SDL_SCANCODE_ESCAPE
                        Running = #False
                    Case SDL3::#SDL_SCANCODE_SPACE
                        BgIndex = (BgIndex + 1) % 4
                    Case SDL3::#SDL_SCANCODE_V
                        VSyncOn = Bool(Not VSyncOn)
                        SDL3::SetRenderVSync(*Renderer, Bool(VSyncOn))
                EndSelect
        EndSelect
    Wend

    ; --- Continuous keyboard polling for smooth movement ---
    Define NumKeys, *KbState = SDL3::GetKeyboardState(@NumKeys)
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_LEFT)  : PlayerX - PlayerSpeed : EndIf
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_RIGHT) : PlayerX + PlayerSpeed : EndIf
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_UP)    : PlayerY - PlayerSpeed : EndIf
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_DOWN)  : PlayerY + PlayerSpeed : EndIf
    If PlayerX < 0                  : PlayerX = 0                  : EndIf
    If PlayerY < 0                  : PlayerY = 0                  : EndIf
    If PlayerX > 800 - PlayerSize   : PlayerX = 800 - PlayerSize   : EndIf
    If PlayerY > 600 - PlayerSize   : PlayerY = 600 - PlayerSize   : EndIf

    Angle + 1.5

    ; --- Render ---
    SDL3::SetRenderDrawColor(*Renderer, BgR(BgIndex), BgG(BgIndex), BgB(BgIndex), 255)
    SDL3::RenderClear(*Renderer)

    ; Decorative diagonal lines
    SDL3::SetRenderDrawColor(*Renderer, 60, 60, 80, 255)
    Define I
    For I = 0 To 800 Step 40
        SDL3::RenderLine(*Renderer, I, 0, 0, I * 600 / 800)
    Next

    ; A row of outline rectangles in different colors
    Define R.SDL3::SDL_FRect
    For I = 0 To 5
        R\x = 20 + I * 50
        R\y = 540
        R\w = 40
        R\h = 40
        SDL3::SetRenderDrawColor(*Renderer, 80 + I * 30, 200 - I * 30, 100, 255)
        SDL3::RenderRect(*Renderer, @R)
    Next

    ; Three semi-transparent overlapping circles (well, rects standing in for circles)
    SDL3::SetRenderDrawBlendMode(*Renderer, SDL3::#SDL_BLENDMODE_BLEND)
    For I = 0 To 2
        R\x = 500 + I * 50
        R\y = 80
        R\w = 100
        R\h = 100
        Select I
            Case 0 : SDL3::SetRenderDrawColor(*Renderer, 255, 50, 50, 128)
            Case 1 : SDL3::SetRenderDrawColor(*Renderer, 50, 255, 50, 128)
            Case 2 : SDL3::SetRenderDrawColor(*Renderer, 50, 50, 255, 128)
        EndSelect
        SDL3::RenderFillRect(*Renderer, @R)
    Next
    SDL3::SetRenderDrawBlendMode(*Renderer, SDL3::#SDL_BLENDMODE_NONE)

    ; Rotating checkerboard texture in upper-left area
    If *Texture
        Define DstRect.SDL3::SDL_FRect
        DstRect\x = 100
        DstRect\y = 200
        DstRect\w = 128
        DstRect\h = 128
        SDL3::RenderTextureRotated(*Renderer, *Texture, 0, @DstRect, Angle, 0, SDL3::#SDL_FLIP_NONE)
    EndIf

    ; The player rectangle (filled bright orange)
    R\x = PlayerX
    R\y = PlayerY
    R\w = PlayerSize
    R\h = PlayerSize
    SDL3::SetRenderDrawColor(*Renderer, 240, 140, 40, 255)
    SDL3::RenderFillRect(*Renderer, @R)

    ; Debug text overlay
    SDL3::SetRenderDrawColor(*Renderer, 255, 255, 255, 255)
    SDL3::RenderDebugText(*Renderer, 10, 10, "Pure_SDL3 Renderer Demo")
    SDL3::RenderDebugText(*Renderer, 10, 25, "Renderer: " + SDL3::GetRendererName(*Renderer))
    SDL3::RenderDebugText(*Renderer, 10, 40, "FPS:      " + Str(DisplayedFps))
    SDL3::RenderDebugText(*Renderer, 10, 55, "VSync:    " + Bool(VSyncOn))
    SDL3::RenderDebugText(*Renderer, 10, 70, "Player:   " + StrF(PlayerX, 0) + ", " + StrF(PlayerY, 0))
    SDL3::RenderDebugText(*Renderer, 10, 95, "[Arrows] move  [SPACE] bg color  [V] vsync  [Esc] quit")

    SDL3::RenderPresent(*Renderer)

    ; --- FPS counter (updates once per second) ---
    FpsCounter + 1
    Define Now = ElapsedMilliseconds()
    If Now - FpsTimer >= 1000
        DisplayedFps = FpsCounter
        FpsCounter = 0
        FpsTimer = Now
    EndIf
Wend

If *Texture : SDL3::DestroyTexture(*Texture) : EndIf
SDL3::DestroyRenderer(*Renderer)
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
