; ---------------------------------------------------------------------------
;   Smoke test #1 - load SDL3, print version + revision, exercise the Error API.
;   Verifies the binding mechanism end-to-end before we wrap the rest.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        PrintN("")
        PrintN("Press Enter to exit.")
        Input()
        End
    EndIf

    Define V.l = SDL3::GetVersion()
    PrintN("SDL Version (packed):   " + Str(V))
    PrintN("SDL Version (string):   " + Str(SDL3::VersionNumMajor(V)) + "." +
                                        Str(SDL3::VersionNumMinor(V)) + "." +
                                        Str(SDL3::VersionNumMicro(V)))
    PrintN("SDL Revision:           " + SDL3::GetRevision())
    PrintN("At least 3.0.0?         " + Str(SDL3::VersionAtLeast(3, 0, 0)))
    PrintN("At least 99.0.0?        " + Str(SDL3::VersionAtLeast(99, 0, 0)))

    PrintN("")
    PrintN("--- Error API ---")

    ; Confirm a freshly cleared error reads as empty
    SDL3::ClearError()
    PrintN("After ClearError:       '" + SDL3::GetError() + "'")

    ; Set a message containing a literal '%d' - should not be interpreted by printf
    SDL3::SetError("Test error containing %d which should print literally")
    PrintN("After SetError:         " + SDL3::GetError())

    SDL3::InvalidParamError("foo")
    PrintN("InvalidParamError:      " + SDL3::GetError())

    SDL3::Unsupported()
    PrintN("Unsupported:            " + SDL3::GetError())

    SDL3::OutOfMemory()
    PrintN("OutOfMemory:            " + SDL3::GetError())

    SDL3::ClearError()
    PrintN("After final ClearError: '" + SDL3::GetError() + "'")

    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
