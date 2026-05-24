; ---------------------------------------------------------------------------
;   Smoke test #10 - Keyboard + Mouse (no-window subset).
;   Exercises device enumeration, name lookups, modifier state, the keyboard
;   state array, the global mouse state, and cursor creation/management.
;   Window-dependent functions (text input, focus, relative mode) are wrapped
;   but not tested here - they need a real SDL_Window.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf


If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        Input()
        End
    EndIf

    SDL3::Init(SDL3::#SDL_INIT_VIDEO)   ; VIDEO implies EVENTS and brings input subsystems online

    PrintN("--- Device presence ---")
    PrintN("HasKeyboard:           " + Str(SDL3::HasKeyboard())               + " (expect 1)")
    PrintN("HasMouse:              " + Str(SDL3::HasMouse())                  + " (expect 1)")
    PrintN("HasScreenKeyboardSupport: " + Str(SDL3::HasScreenKeyboardSupport()))

    PrintN("")
    PrintN("--- Keyboard enumeration ---")
    Define KbCount.l = 0
    Define *Kbs = SDL3::GetKeyboards(@KbCount)
    PrintN("GetKeyboards count:    " + Str(KbCount))
    If *Kbs And KbCount > 0
        Define I
        For I = 0 To KbCount - 1
            Define KbId.l = PeekL(*Kbs + I * 4)   ; SDL_KeyboardID = Uint32
            PrintN("  [" + Str(I) + "] id=" + Str(KbId) + "  name='" + SDL3::GetKeyboardNameForID(KbId) + "'")
        Next
        SDL3::FreeMem(*Kbs)
    EndIf

    PrintN("")
    PrintN("--- Mouse enumeration ---")
    Define MsCount.l = 0
    Define *Ms = SDL3::GetMice(@MsCount)
    PrintN("GetMice count:         " + Str(MsCount))
    If *Ms And MsCount > 0
        For I = 0 To MsCount - 1
            Define MsId.l = PeekL(*Ms + I * 4)
            PrintN("  [" + Str(I) + "] id=" + Str(MsId) + "  name='" + SDL3::GetMouseNameForID(MsId) + "'")
        Next
        SDL3::FreeMem(*Ms)
    EndIf

    PrintN("")
    PrintN("--- Modifier state roundtrip ---")
    Define OriginalMod.w = SDL3::GetModState()
    PrintN("Initial mod state:     " + Hex(OriginalMod))
    SDL3::SetModState(SDL3::#SDL_KMOD_LSHIFT | SDL3::#SDL_KMOD_LCTRL)
    PrintN("After set LSHIFT|LCTRL: " + Hex(SDL3::GetModState()) + " (expect 41)")
    SDL3::SetModState(OriginalMod)
    PrintN("After restore:         " + Hex(SDL3::GetModState()))

    PrintN("")
    PrintN("--- Scancode <-> Keycode roundtrip ---")
    Define KeyA.l   = SDL3::GetKeyFromScancode(SDL3::#SDL_SCANCODE_A, 0, #False)
    PrintN("Scancode A -> Key:     " + Hex(KeyA) + " (expect 61 = 'a')")
    Define ModOut.w = 0
    Define ScA.l    = SDL3::GetScancodeFromKey(SDL3::#SDLK_A, @ModOut)
    PrintN("Key 'a' -> Scancode:   " + Str(ScA) + " (expect 4 = SDL_SCANCODE_A)")

    PrintN("")
    PrintN("--- Name lookups ---")
    PrintN("Name of SDL_SCANCODE_A:        '" + SDL3::GetScancodeName(SDL3::#SDL_SCANCODE_A)        + "'")
    PrintN("Name of SDL_SCANCODE_ESCAPE:   '" + SDL3::GetScancodeName(SDL3::#SDL_SCANCODE_ESCAPE)   + "'")
    PrintN("Name of SDL_SCANCODE_F1:       '" + SDL3::GetScancodeName(SDL3::#SDL_SCANCODE_F1)       + "'")
    PrintN("Name of SDL_SCANCODE_RIGHT:    '" + SDL3::GetScancodeName(SDL3::#SDL_SCANCODE_RIGHT)    + "'")
    PrintN("Name of SDLK_a:                '" + SDL3::GetKeyName(SDL3::#SDLK_A)                     + "'")
    PrintN("Name of SDLK_RETURN:           '" + SDL3::GetKeyName(SDL3::#SDLK_RETURN)                + "'")
    PrintN("Name of SDLK_F1:               '" + SDL3::GetKeyName(SDL3::#SDLK_F1)                    + "'")

    PrintN("")
    PrintN("--- Reverse name lookups ---")
    PrintN("Scancode from 'A':     " + Str(SDL3::GetScancodeFromName("A"))     + " (expect 4)")
    PrintN("Scancode from 'Right': " + Str(SDL3::GetScancodeFromName("Right")) + " (expect 79)")
    PrintN("Scancode from 'F1':    " + Str(SDL3::GetScancodeFromName("F1"))    + " (expect 58)")
    PrintN("Key from 'a':          " + Hex(SDL3::GetKeyFromName("a"))          + " (expect 61)")
    PrintN("Key from 'Return':     " + Hex(SDL3::GetKeyFromName("Return"))     + " (expect D)")
    PrintN("Key from 'F1':         " + Hex(SDL3::GetKeyFromName("F1"))         + " (expect 4000003A)")

    PrintN("")
    PrintN("--- Keyboard state array ---")
    Define NumKeys.l = 0
    Define *KbState = SDL3::GetKeyboardState(@NumKeys)
    PrintN("Numkeys:               " + Str(NumKeys) + " (expect " + Str(SDL3::#SDL_SCANCODE_COUNT) + ")")
    PrintN("State pointer:         " + Bool(*KbState <> 0))
    ; Sample a few scancodes (should all be 0 unless user is holding keys)
    PrintN("Pressed (A/SPACE/ESC): " +
           Str(PeekB(*KbState + SDL3::#SDL_SCANCODE_A))     + "/" +
           Str(PeekB(*KbState + SDL3::#SDL_SCANCODE_SPACE)) + "/" +
           Str(PeekB(*KbState + SDL3::#SDL_SCANCODE_ESCAPE)))

    PrintN("")
    PrintN("--- Global mouse state ---")
    Define MX.f = 0.0, MY.f = 0.0
    Define MButtons.l = SDL3::GetGlobalMouseState(@MX, @MY)
    PrintN("Position:              " + StrF(MX, 1) + ", " + StrF(MY, 1))
    PrintN("Buttons mask:          " + Hex(MButtons))
    PrintN("  LMB pressed?:        " + Str(Bool(MButtons & SDL3::#SDL_BUTTON_LMASK)))
    PrintN("  RMB pressed?:        " + Str(Bool(MButtons & SDL3::#SDL_BUTTON_RMASK)))

    PrintN("")
    PrintN("--- Cursor: system cursor + visibility ---")
    PrintN("CursorVisible initially: " + Str(SDL3::CursorVisible()))
    Define *DefCursor = SDL3::GetDefaultCursor()
    PrintN("Default cursor ptr:    " + Hex(*DefCursor) + " (expect non-zero)")
    Define *CrossCursor = SDL3::CreateSystemCursor(SDL3::#SDL_SYSTEM_CURSOR_CROSSHAIR)
    PrintN("Crosshair cursor ptr:  " + Hex(*CrossCursor) + " (expect non-zero)")
    If *CrossCursor
        SDL3::SetCursor(*CrossCursor)
        Define *Current = SDL3::GetCursor()
        PrintN("After SetCursor, GetCursor=  " + Hex(*Current) + " (expect = crosshair)")
        ; Restore default before destroying
        SDL3::SetCursor(*DefCursor)
        SDL3::DestroyCursor(*CrossCursor)
        PrintN("Restored default + destroyed crosshair")
    EndIf

    PrintN("")
    PrintN("--- Cursor: monochrome (8x8 zeroed data) ---")
    Define CurData.q = 0   ; 8 bytes, all 0 - cursor is fully transparent
    Define CurMask.q = 0   ; 8 bytes, all 0 - no visible pixels
    Define *MonoC    = SDL3::CreateCursor(@CurData, @CurMask, 8, 8, 0, 0)
    PrintN("CreateCursor 8x8 ptr:  " + Hex(*MonoC) + " (expect non-zero)")
    If *MonoC
        SDL3::DestroyCursor(*MonoC)
    EndIf

    SDL3::Quit()
    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
