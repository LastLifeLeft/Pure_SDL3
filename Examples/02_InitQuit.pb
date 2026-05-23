; ---------------------------------------------------------------------------
;   Smoke test #2 - Init / Quit / WasInit / AppMetadata / RunOnMainThread.
;   Exercises subsystem flags (including implied flags like EVENTS) and the
;   main-thread callback path.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

; --- Callback used by RunOnMainThread. ProcedureC matches SDL's SDLCALL convention.
Global CallbackFired = 0

ProcedureC MainThreadCallback(*UserData)
    CallbackFired = *UserData    ; store the userdata sentinel so we can verify it
EndProcedure

If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        Input()
        End
    EndIf

    PrintN("--- IsMainThread ---")
    PrintN("IsMainThread (pre-init): " + Str(SDL3::IsMainThread()))

    PrintN("")
    PrintN("--- WasInit before Init ---")
    PrintN("WasInit(0):              " + Hex(SDL3::WasInit(0)))

    PrintN("")
    PrintN("--- Init(VIDEO) ---")
    If SDL3::Init(SDL3::#SDL_INIT_VIDEO)
        PrintN("Init succeeded")
    Else
        PrintN("Init failed: " + SDL3::GetError())
    EndIf
    ; VIDEO implies EVENTS, so WasInit(0) should report VIDEO|EVENTS = $4020
    PrintN("WasInit(0):              " + Hex(SDL3::WasInit(0)))
    PrintN("WasInit(VIDEO):          " + Hex(SDL3::WasInit(SDL3::#SDL_INIT_VIDEO)))
    PrintN("WasInit(EVENTS):         " + Hex(SDL3::WasInit(SDL3::#SDL_INIT_EVENTS)))
    PrintN("WasInit(AUDIO):          " + Hex(SDL3::WasInit(SDL3::#SDL_INIT_AUDIO)) + " (expect 0)")

    PrintN("")
    PrintN("--- InitSubSystem(GAMEPAD) ---")
    SDL3::InitSubSystem(SDL3::#SDL_INIT_GAMEPAD)
    ; GAMEPAD implies JOYSTICK; JOYSTICK implies EVENTS
    PrintN("WasInit(GAMEPAD):        " + Hex(SDL3::WasInit(SDL3::#SDL_INIT_GAMEPAD)))
    PrintN("WasInit(JOYSTICK):       " + Hex(SDL3::WasInit(SDL3::#SDL_INIT_JOYSTICK)))

    PrintN("")
    PrintN("--- QuitSubSystem(VIDEO) ---")
    SDL3::QuitSubSystem(SDL3::#SDL_INIT_VIDEO)
    PrintN("WasInit(VIDEO):          " + Hex(SDL3::WasInit(SDL3::#SDL_INIT_VIDEO)) + " (expect 0)")
    PrintN("WasInit(GAMEPAD):        " + Hex(SDL3::WasInit(SDL3::#SDL_INIT_GAMEPAD)))

    PrintN("")
    PrintN("--- App metadata ---")
    SDL3::SetAppMetadata("Pure_SDL3 Test", "0.1.0", "com.lastlife.puresdl3.test")
    PrintN("name:       " + SDL3::GetAppMetadataProperty(SDL3::#SDL_PROP_APP_METADATA_NAME_STRING))
    PrintN("version:    " + SDL3::GetAppMetadataProperty(SDL3::#SDL_PROP_APP_METADATA_VERSION_STRING))
    PrintN("identifier: " + SDL3::GetAppMetadataProperty(SDL3::#SDL_PROP_APP_METADATA_IDENTIFIER_STRING))

    SDL3::SetAppMetadataProperty(SDL3::#SDL_PROP_APP_METADATA_CREATOR_STRING, "LastLife")
    PrintN("creator:    " + SDL3::GetAppMetadataProperty(SDL3::#SDL_PROP_APP_METADATA_CREATOR_STRING))

    PrintN("")
    PrintN("--- RunOnMainThread ---")
    Define Sentinel = $C0FFEE
    If SDL3::RunOnMainThread(@MainThreadCallback(), Sentinel, #True)
        PrintN("RunOnMainThread returned true")
        PrintN("Callback fired with userdata: " + Hex(CallbackFired) + " (expect " + Hex(Sentinel) + ")")
    Else
        PrintN("RunOnMainThread failed: " + SDL3::GetError())
    EndIf

    PrintN("")
    PrintN("--- Quit ---")
    SDL3::Quit()
    PrintN("WasInit(0) after Quit:   " + Hex(SDL3::WasInit(0)) + " (expect 0)")

    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf

; IDE Options = PureBasic 6.40 (Windows - x64)
; CursorPosition = 19
; Folding = 9
; EnableXP
; DPIAware