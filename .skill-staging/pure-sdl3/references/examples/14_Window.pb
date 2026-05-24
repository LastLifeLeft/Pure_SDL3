; ---------------------------------------------------------------------------
;   Smoke test #14 - FIRST INTERACTIVE DEMO!
;   Opens a real window, paints a moving rectangle on a surface, and runs a
;   live event loop using Keyboard + Window events. Exit via Esc or close.
;
;   Controls:
;     - Arrow keys: move the rectangle
;     - SPACE:      cycle background colour
;     - Esc / window close: quit
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf


If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    MessageRequester("Pure_SDL3", "Failed to load SDL3.dll")
    End
EndIf

If Not SDL3::Init(SDL3::#SDL_INIT_VIDEO)
    MessageRequester("Pure_SDL3", "SDL_Init failed: " + SDL3::GetError())
    End
EndIf

SDL3::SetAppMetadata("Pure_SDL3 Window Demo", "0.1.0", "com.lastlife.puresdl3.demo")

; --- Video driver + display info --------------------------------------------
Define Info.s = "Driver: " + SDL3::GetCurrentVideoDriver() + Chr(10)

Define PrimaryID.l = SDL3::GetPrimaryDisplay()
Info + "Primary display: " + Str(PrimaryID) + " (" + SDL3::GetDisplayName(PrimaryID) + ")" + Chr(10)

Define DisplayRect.SDL3::SDL_Rect
SDL3::GetDisplayBounds(PrimaryID, @DisplayRect)
Info + "Bounds: " + Str(DisplayRect\w) + "x" + Str(DisplayRect\h) +
       " @ (" + Str(DisplayRect\x) + "," + Str(DisplayRect\y) + ")" + Chr(10)

Define *Mode.SDL3::SDL_DisplayMode = SDL3::GetCurrentDisplayMode(PrimaryID)
If *Mode
    Info + "Current mode: " + Str(*Mode\w) + "x" + Str(*Mode\h) +
           " @ " + StrF(*Mode\refresh_rate, 1) + " Hz" + Chr(10)
EndIf
Debug Info

; --- Create the window ------------------------------------------------------
Define *Win = SDL3::CreateWindow("Pure_SDL3 Demo - Arrows move, SPACE cycles colour, Esc quits",
                                 800, 600,
                                 SDL3::#SDL_WINDOW_RESIZABLE)
If *Win = 0
    MessageRequester("Pure_SDL3", "CreateWindow failed: " + SDL3::GetError())
    SDL3::Quit()
    End
EndIf

Define WinID.l = SDL3::GetWindowID(*Win)
Debug "Window ID: " + Str(WinID)
Debug "Window flags: " + Hex(SDL3::GetWindowFlags(*Win))
Define ScaleW.l, ScaleH.l
SDL3::GetWindowSize(*Win, @ScaleW, @ScaleH)
Debug "Window size:  " + Str(ScaleW) + " x " + Str(ScaleH)

; --- Game state -------------------------------------------------------------
Define RectX.l   = 350
Define RectY.l   = 250
Define RectSize.l = 80
Define RectSpeed.l = 8
Define BgColorIndex.l = 0
Define ColourCount.l  = 4
; Backgrounds: dark blue, dark green, dark red, near-black
Dim BgR.b(3) : Dim BgG.b(3) : Dim BgB.b(3)
BgR(0) = 25  : BgG(0) = 30  : BgB(0) = 60       ; deep blue
BgR(1) = 25  : BgG(1) = 60  : BgB(1) = 30       ; deep green
BgR(2) = 70  : BgG(2) = 25  : BgB(2) = 25       ; deep red
BgR(3) = 16  : BgG(3) = 16  : BgB(3) = 20       ; near black

; --- Event loop -------------------------------------------------------------
Define Event.SDL3::SDL_Event
Define Running.b = #True
Define WinW.l = 800, WinH.l = 600

While Running

    While SDL3::PollEvent(@Event)
        Select Event\type
            Case SDL3::#SDL_EVENT_QUIT, SDL3::#SDL_EVENT_WINDOW_CLOSE_REQUESTED
                Running = #False

            Case SDL3::#SDL_EVENT_KEY_DOWN
                Select Event\key\scancode
                    Case SDL3::#SDL_SCANCODE_ESCAPE
                        Running = #False
                    Case SDL3::#SDL_SCANCODE_SPACE
                        BgColorIndex = (BgColorIndex + 1) % ColourCount
                EndSelect

            Case SDL3::#SDL_EVENT_WINDOW_RESIZED, SDL3::#SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED
                WinW = Event\window\data1
                WinH = Event\window\data2
                ; Surface invalidated by resize; force refresh next paint
                SDL3::DestroyWindowSurface(*Win)
        EndSelect
    Wend

    ; --- Keyboard state polling (smooth movement) ---
    Define NumKeys.l, *KbState = SDL3::GetKeyboardState(@NumKeys)
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_LEFT)  : RectX - RectSpeed : EndIf
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_RIGHT) : RectX + RectSpeed : EndIf
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_UP)    : RectY - RectSpeed : EndIf
    If PeekB(*KbState + SDL3::#SDL_SCANCODE_DOWN)  : RectY + RectSpeed : EndIf

    ; Clamp to window
    If RectX < 0 : RectX = 0 : EndIf
    If RectY < 0 : RectY = 0 : EndIf
    If RectX > WinW - RectSize : RectX = WinW - RectSize : EndIf
    If RectY > WinH - RectSize : RectY = WinH - RectSize : EndIf

    ; --- Paint ---
    Define *Surface = SDL3::GetWindowSurface(*Win)
    If *Surface
        ; Background
        Define BgPixel.l = SDL3::MapSurfaceRGB(*Surface, BgR(BgColorIndex), BgG(BgColorIndex), BgB(BgColorIndex))
        SDL3::FillSurfaceRect(*Surface, 0, BgPixel)

        ; Player rectangle (bright orange)
        Define R.SDL3::SDL_Rect
        R\x = RectX : R\y = RectY : R\w = RectSize : R\h = RectSize
        Define FgPixel.l = SDL3::MapSurfaceRGB(*Surface, 240, 140, 40)
        SDL3::FillSurfaceRect(*Surface, @R, FgPixel)

        SDL3::UpdateWindowSurface(*Win)
    EndIf

    Delay(16)   ; ~60 fps cap
Wend

SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
