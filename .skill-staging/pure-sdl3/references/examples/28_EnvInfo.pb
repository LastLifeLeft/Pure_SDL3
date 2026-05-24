; ---------------------------------------------------------------------------
;   Smoke test #28 - Filesystem helpers + Locale.
;
;   Pure console info-dump:
;     * GetBasePath        - exe directory (SDL-owned)
;     * GetCWD             - process working directory
;     * GetPrefPath        - platform-correct user data dir for "Pure_SDL3"
;                            (also CREATES the directory if it doesn't exist)
;     * GetPathInfo        - type / size / timestamps for the exe
;     * EnumerateDirectory - list files in the exe folder via ProcedureC cb
;     * GetPreferredLocales- user's preferred languages from the OS
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If OpenConsole() = 0 : MessageRequester("Pure_SDL3", "Failed to open console") : End : EndIf


If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    PrintN("Failed to load SDL3.dll") : Input() : End
EndIf
; Audio init is harmless and gets the library fully up.
If Not SDL3::Init(SDL3::#SDL_INIT_AUDIO)
    PrintN("SDL_Init failed: " + SDL3::GetError()) : Input() : End
EndIf


; ---- Paths -------------------------------------------------------------
PrintN("--- Paths ---")
PrintN("Base path : " + SDL3::GetBasePath())
PrintN("CWD       : " + SDL3::GetCWD())

; GetPrefPath creates the directory chain if needed.
;   Windows -> %APPDATA%\Pure_SDL3\EnvInfo\
;   Linux   -> ~/.local/share/Pure_SDL3/EnvInfo/
;   macOS   -> ~/Library/Application Support/Pure_SDL3/EnvInfo/
PrintN("Pref path : " + SDL3::GetPrefPath("Pure_SDL3", "EnvInfo"))


; ---- PathInfo on the exe itself ----------------------------------------
PrintN("")
PrintN("--- PathInfo for this .exe ---")
Define Info.SDL3::SDL_PathInfo
If SDL3::GetPathInfo(ProgramFilename(), @Info)
    Define TypeName.s
    Select Info\type
        Case SDL3::#SDL_PATHTYPE_FILE      : TypeName = "FILE"
        Case SDL3::#SDL_PATHTYPE_DIRECTORY : TypeName = "DIRECTORY"
        Case SDL3::#SDL_PATHTYPE_OTHER     : TypeName = "OTHER"
        Default                            : TypeName = "NONE"
    EndSelect
    PrintN("  type        = " + TypeName)
    PrintN("  size        = " + Str(Info\size) + " bytes")
    ; SDL_Time = nanoseconds since Unix epoch. Convert to seconds for FormatDate.
    PrintN("  created     = " + FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Info\create_time / 1000000000))
    PrintN("  modified    = " + FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Info\modify_time / 1000000000))
    PrintN("  accessed    = " + FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Info\access_time / 1000000000))
Else
    PrintN("  GetPathInfo failed: " + SDL3::GetError())
EndIf


; ---- EnumerateDirectory --------------------------------------------------
; SDL_EnumerateDirectoryCallback returns SDL_EnumerationResult; SDLCALL = ProcedureC.
;   Returning #SDL_ENUM_CONTINUE keeps iterating; SUCCESS/FAILURE stop early.
ProcedureC.l ListEntry(*UserData, *DirName, *FileName)
    Protected Name.s = PeekS(*FileName, -1, #PB_UTF8)
    PrintN("  " + Name)
    ProcedureReturn SDL3::#SDL_ENUM_CONTINUE
EndProcedure

PrintN("")
PrintN("--- EnumerateDirectory(" + SDL3::GetBasePath() + ") ---")
If Not SDL3::EnumerateDirectory(SDL3::GetBasePath(), @ListEntry(), 0)
    PrintN("  EnumerateDirectory failed: " + SDL3::GetError())
EndIf


; ---- Preferred locales --------------------------------------------------
PrintN("")
PrintN("--- Preferred locales ---")
Define LocaleCount.l = 0
Define *LocalesArr = SDL3::GetPreferredLocales(@LocaleCount)
If *LocalesArr And LocaleCount > 0
    PrintN("  (" + Str(LocaleCount) + " preferred):")
    Define i
    For i = 0 To LocaleCount - 1
        Define *Locale.SDL3::SDL_Locale = PeekI(*LocalesArr + i * SizeOf(Integer))
        If *Locale = 0
            Break
        EndIf
        Define Lang.s    = PeekS(*Locale\language, -1, #PB_UTF8)
        Define Country.s = ""
        If *Locale\country
            Country = PeekS(*Locale\country, -1, #PB_UTF8)
        EndIf
        If Country = ""
            PrintN("  " + Lang)
        Else
            PrintN("  " + Lang + "-" + Country)
        EndIf
    Next
    SDL3::FreeMem(*LocalesArr)
Else
    PrintN("  GetPreferredLocales returned no entries: " + SDL3::GetError())
EndIf


PrintN("")
PrintN("Done.")

SDL3::Quit()
SDL3::UnloadLibrary()
CloseConsole()
