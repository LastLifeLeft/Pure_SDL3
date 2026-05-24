; ---------------------------------------------------------------------------
;   Smoke test #3 - Hints API.
;   Exercises Set/Get/Reset, priorities, GetHintBoolean, and the change
;   callback (Add/Remove). Verifies UTF-8 strings round-trip both ways
;   (PB string -> SDL, and SDL char* -> PB string inside the callback).
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

; --- Callback bookkeeping (callback procedures must come before they are used).
Global CallbackFired = 0
Global CallbackHintName.s
Global CallbackOldValue.s
Global CallbackNewValue.s
Global CallbackUserData.i

; SDL_HintCallback signature: (void *userdata, const char *name, const char *oldValue, const char *newValue)
ProcedureC OnHintChanged(*UserData, *Name, *OldValue, *NewValue)
    CallbackFired + 1
    CallbackUserData = *UserData
    CallbackHintName = PeekS(*Name, -1, #PB_UTF8)
    If *OldValue
        CallbackOldValue = PeekS(*OldValue, -1, #PB_UTF8)
    Else
        CallbackOldValue = "<NULL>"
    EndIf
    If *NewValue
        CallbackNewValue = PeekS(*NewValue, -1, #PB_UTF8)
    Else
        CallbackNewValue = "<NULL>"
    EndIf
EndProcedure


If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        Input()
        End
    EndIf

    PrintN("--- Set / Get roundtrip ---")
    SDL3::SetHint(SDL3::#SDL_HINT_RENDER_DRIVER, "opengl")
    PrintN("RENDER_DRIVER:       " + SDL3::GetHint(SDL3::#SDL_HINT_RENDER_DRIVER) + " (expect opengl)")

    ; UTF-8 round-trip with non-ASCII content. Console may mojibake on display,
    ; but the PB-level equality check below proves the wrapper marshals correctly.
    Define UtfInput.s = "Pürë_SDL3 — héllo"
    SDL3::SetHint(SDL3::#SDL_HINT_APP_NAME, UtfInput)
    Define UtfReturned.s = SDL3::GetHint(SDL3::#SDL_HINT_APP_NAME)
    PrintN("APP_NAME (display):  " + UtfReturned + "  (mojibake here = console cp1252)")
    PrintN("  input  Len:        " + Str(Len(UtfInput)) + " chars")
    PrintN("  output Len:        " + Str(Len(UtfReturned)) + " chars")
    PrintN("  PB equality:       " + Str(Bool(UtfInput = UtfReturned)) + " (expect 1)")

    PrintN("")
    PrintN("--- Priorities ---")
    SDL3::SetHintWithPriority(SDL3::#SDL_HINT_RENDER_DRIVER, "vulkan", SDL3::#SDL_HINT_OVERRIDE)
    PrintN("After OVERRIDE=vulkan: " + SDL3::GetHint(SDL3::#SDL_HINT_RENDER_DRIVER) + " (expect vulkan)")

    ; A NORMAL-priority set should NOT overwrite an OVERRIDE
    SDL3::SetHintWithPriority(SDL3::#SDL_HINT_RENDER_DRIVER, "direct3d", SDL3::#SDL_HINT_NORMAL)
    PrintN("After NORMAL=direct3d: " + SDL3::GetHint(SDL3::#SDL_HINT_RENDER_DRIVER) + " (expect vulkan - OVERRIDE wins)")

    PrintN("")
    PrintN("--- GetHintBoolean ---")
    SDL3::SetHint(SDL3::#SDL_HINT_RENDER_VSYNC, "1")
    PrintN("VSYNC=1, bool:       " + Str(SDL3::GetHintBoolean(SDL3::#SDL_HINT_RENDER_VSYNC, #False)))
    SDL3::SetHint(SDL3::#SDL_HINT_RENDER_VSYNC, "0")
    PrintN("VSYNC=0, bool:       " + Str(SDL3::GetHintBoolean(SDL3::#SDL_HINT_RENDER_VSYNC, #True)))
    PrintN("UNSET hint, default 1: " + Str(SDL3::GetHintBoolean("SDL_THIS_HINT_DOES_NOT_EXIST", #True)))

    PrintN("")
    PrintN("--- ResetHint ---")
    SDL3::SetHint(SDL3::#SDL_HINT_AUDIO_DRIVER, "directsound")
    PrintN("Before reset:        " + SDL3::GetHint(SDL3::#SDL_HINT_AUDIO_DRIVER))
    SDL3::ResetHint(SDL3::#SDL_HINT_AUDIO_DRIVER)
    PrintN("After  reset:        '" + SDL3::GetHint(SDL3::#SDL_HINT_AUDIO_DRIVER) + "' (expect empty)")

    PrintN("")
    PrintN("--- Hint change callback ---")
    Define Sentinel = $BEEF
    ; AddHintCallback fires immediately once with the current value (oldValue=NULL).
    CallbackFired = 0
    SDL3::AddHintCallback(SDL3::#SDL_HINT_GPU_DRIVER, @OnHintChanged(), Sentinel)
    PrintN("Initial fire count:  " + Str(CallbackFired) + " (expect 1)")
    PrintN("  name:              " + CallbackHintName)
    PrintN("  old:               " + CallbackOldValue + "  (expect <NULL>)")
    PrintN("  new:               '" + CallbackNewValue + "'")
    PrintN("  userdata:          " + Hex(CallbackUserData) + "  (expect " + Hex(Sentinel) + ")")

    ; Now set the hint and verify the callback fires again with the change
    CallbackFired = 0
    SDL3::SetHint(SDL3::#SDL_HINT_GPU_DRIVER, "vulkan")
    PrintN("")
    PrintN("After SetHint(vulkan): fire count " + Str(CallbackFired) + " (expect 1)")
    PrintN("  name:              " + CallbackHintName)
    PrintN("  old:               " + CallbackOldValue)
    PrintN("  new:               " + CallbackNewValue + " (expect vulkan)")

    ; Remove the callback - a subsequent change must NOT fire it.
    SDL3::RemoveHintCallback(SDL3::#SDL_HINT_GPU_DRIVER, @OnHintChanged(), Sentinel)
    CallbackFired = 0
    SDL3::SetHint(SDL3::#SDL_HINT_GPU_DRIVER, "d3d12")
    PrintN("")
    PrintN("After Remove + SetHint(d3d12): fire count " + Str(CallbackFired) + " (expect 0)")

    PrintN("")
    PrintN("--- ResetHints (resets everything) ---")
    PrintN("RENDER_DRIVER before: " + SDL3::GetHint(SDL3::#SDL_HINT_RENDER_DRIVER))
    SDL3::ResetHints()
    PrintN("RENDER_DRIVER after:  '" + SDL3::GetHint(SDL3::#SDL_HINT_RENDER_DRIVER) + "' (expect empty)")
    PrintN("APP_NAME after:       '" + SDL3::GetHint(SDL3::#SDL_HINT_APP_NAME) + "' (expect empty)")

    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
