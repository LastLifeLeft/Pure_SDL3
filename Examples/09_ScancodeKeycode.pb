; ---------------------------------------------------------------------------
;   Smoke test #9 - Scancode / Keycode / Keymod constants.
;   These are pure value tables (no functions yet - those land with Keyboard).
;   This test spot-checks a few specific values and the printable-key invariant.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf


If OpenConsole()

    PrintN("--- Scancode spot checks ---")
    PrintN("SDL_SCANCODE_A:           " + Str(SDL3::#SDL_SCANCODE_A)         + " (expect 4)")
    PrintN("SDL_SCANCODE_Z:           " + Str(SDL3::#SDL_SCANCODE_Z)         + " (expect 29)")
    PrintN("SDL_SCANCODE_1:           " + Str(SDL3::#SDL_SCANCODE_1)         + " (expect 30)")
    PrintN("SDL_SCANCODE_0:           " + Str(SDL3::#SDL_SCANCODE_0)         + " (expect 39)")
    PrintN("SDL_SCANCODE_RETURN:      " + Str(SDL3::#SDL_SCANCODE_RETURN)    + " (expect 40)")
    PrintN("SDL_SCANCODE_ESCAPE:      " + Str(SDL3::#SDL_SCANCODE_ESCAPE)    + " (expect 41)")
    PrintN("SDL_SCANCODE_SPACE:       " + Str(SDL3::#SDL_SCANCODE_SPACE)     + " (expect 44)")
    PrintN("SDL_SCANCODE_F1:          " + Str(SDL3::#SDL_SCANCODE_F1)        + " (expect 58)")
    PrintN("SDL_SCANCODE_F12:         " + Str(SDL3::#SDL_SCANCODE_F12)       + " (expect 69)")
    PrintN("SDL_SCANCODE_RIGHT:       " + Str(SDL3::#SDL_SCANCODE_RIGHT)     + " (expect 79)")
    PrintN("SDL_SCANCODE_LCTRL:       " + Str(SDL3::#SDL_SCANCODE_LCTRL)     + " (expect 224)")
    PrintN("SDL_SCANCODE_RGUI:        " + Str(SDL3::#SDL_SCANCODE_RGUI)      + " (expect 231)")
    PrintN("SDL_SCANCODE_MODE:        " + Str(SDL3::#SDL_SCANCODE_MODE)      + " (expect 257)")
    PrintN("SDL_SCANCODE_AC_HOME:     " + Str(SDL3::#SDL_SCANCODE_AC_HOME)   + " (expect 281)")
    PrintN("SDL_SCANCODE_COUNT:       " + Str(SDL3::#SDL_SCANCODE_COUNT)     + " (expect 512)")

    PrintN("")
    PrintN("--- Keycode spot checks (printables: codepoint == keycode) ---")
    PrintN("SDLK_a (ASCII 97):        " + Hex(SDL3::#SDLK_A)      + " (expect 61)")
    PrintN("SDLK_z (ASCII 122):       " + Hex(SDL3::#SDLK_Z)      + " (expect 7A)")
    PrintN("SDLK_0 (ASCII 48):        " + Hex(SDL3::#SDLK_0)      + " (expect 30)")
    PrintN("SDLK_RETURN ('\\r' = 13):  " + Hex(SDL3::#SDLK_RETURN) + " (expect D)")
    PrintN("SDLK_SPACE (32):          " + Hex(SDL3::#SDLK_SPACE)  + " (expect 20)")
    PrintN("SDLK_TAB ('\\t' = 9):      " + Hex(SDL3::#SDLK_TAB)    + " (expect 9)")

    PrintN("")
    PrintN("--- Keycode spot checks (scancode-mapped: SDLK_SCANCODE_MASK | scancode) ---")
    PrintN("SDLK_SCANCODE_MASK:       " + Hex(SDL3::#SDLK_SCANCODE_MASK) + " (expect 40000000)")
    PrintN("SDLK_F1:                  " + Hex(SDL3::#SDLK_F1)            + " (expect 4000003A)")
    PrintN("  scancode-decode F1:     " + Str(SDL3::#SDLK_F1 & ~SDL3::#SDLK_SCANCODE_MASK) +
                                          " (expect " + Str(SDL3::#SDL_SCANCODE_F1) + ")")
    PrintN("SDLK_RIGHT:               " + Hex(SDL3::#SDLK_RIGHT)         + " (expect 4000004F)")
    PrintN("  scancode-decode RIGHT:  " + Str(SDL3::#SDLK_RIGHT & ~SDL3::#SDLK_SCANCODE_MASK) +
                                          " (expect " + Str(SDL3::#SDL_SCANCODE_RIGHT) + ")")
    PrintN("SDLK_LCTRL:               " + Hex(SDL3::#SDLK_LCTRL)         + " (expect 400000E0)")

    PrintN("")
    PrintN("--- Keycode extended (SDLK_EXTENDED_MASK) ---")
    PrintN("SDLK_EXTENDED_MASK:       " + Hex(SDL3::#SDLK_EXTENDED_MASK) + " (expect 20000000)")
    PrintN("SDLK_LMETA:               " + Hex(SDL3::#SDLK_LMETA)         + " (expect 20000004)")
    PrintN("SDLK_RHYPER:              " + Hex(SDL3::#SDLK_RHYPER)        + " (expect 20000007)")

    PrintN("")
    PrintN("--- Keymod flags ---")
    PrintN("SDL_KMOD_NONE:            " + Hex(SDL3::#SDL_KMOD_NONE)   + " (expect 0)")
    PrintN("SDL_KMOD_LSHIFT:          " + Hex(SDL3::#SDL_KMOD_LSHIFT) + " (expect 1)")
    PrintN("SDL_KMOD_RSHIFT:          " + Hex(SDL3::#SDL_KMOD_RSHIFT) + " (expect 2)")
    PrintN("SDL_KMOD_LCTRL:           " + Hex(SDL3::#SDL_KMOD_LCTRL)  + " (expect 40)")
    PrintN("SDL_KMOD_SCROLL:          " + Hex(SDL3::#SDL_KMOD_SCROLL) + " (expect 8000)")
    PrintN("")
    PrintN("--- Keymod combined masks (compile-time OR expressions) ---")
    PrintN("SDL_KMOD_CTRL:            " + Hex(SDL3::#SDL_KMOD_CTRL)  + " (expect C0  = $40 | $80)")
    PrintN("SDL_KMOD_SHIFT:           " + Hex(SDL3::#SDL_KMOD_SHIFT) + " (expect 3   = $1 | $2)")
    PrintN("SDL_KMOD_ALT:             " + Hex(SDL3::#SDL_KMOD_ALT)   + " (expect 300 = $100 | $200)")
    PrintN("SDL_KMOD_GUI:             " + Hex(SDL3::#SDL_KMOD_GUI)   + " (expect C00 = $400 | $800)")

    PrintN("")
    PrintN("--- Build a hypothetical KeyboardEvent ---")
    Define E.SDL3::SDL_Event
    E\key\type     = SDL3::#SDL_EVENT_KEY_DOWN
    E\key\scancode = SDL3::#SDL_SCANCODE_A
    E\key\key      = SDL3::#SDLK_A
    E\key\keymod   = SDL3::#SDL_KMOD_LSHIFT | SDL3::#SDL_KMOD_LCTRL
    E\key\down     = 1
    E\key\repeat   = 0
    PrintN("scancode=" + Str(E\key\scancode) + " (A=" + Str(SDL3::#SDL_SCANCODE_A) + ")")
    PrintN("keycode= " + Hex(E\key\key)      + " (a = 61)")
    PrintN("keymod=  " + Hex(E\key\keymod)   + " (LSHIFT|LCTRL = 41)")
    PrintN("Has CTRL?  " + Str(Bool((E\key\keymod & SDL3::#SDL_KMOD_CTRL) <> 0))  + " (expect 1)")
    PrintN("Has SHIFT? " + Str(Bool((E\key\keymod & SDL3::#SDL_KMOD_SHIFT) <> 0)) + " (expect 1)")
    PrintN("Has ALT?   " + Str(Bool((E\key\keymod & SDL3::#SDL_KMOD_ALT) <> 0))   + " (expect 0)")

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
