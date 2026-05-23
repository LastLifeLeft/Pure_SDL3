; ---------------------------------------------------------------------------
;   Smoke test #5 - Properties API.
;   Exercises every typed setter/getter, HasProperty, GetPropertyType,
;   ClearProperty, CopyProperties, Lock/Unlock, EnumerateProperties,
;   SetPointerPropertyWithCleanup, and global properties.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

; --- EnumerateProperties callback ------------------------------------------
; Signature: void(*)(void *userdata, SDL_PropertiesID props, const char *name)
Global EnumCount = 0
Global EnumNames.s

ProcedureC OnEnumProperty(*UserData, Props.l, *Name)
    EnumCount + 1
    Define ThisName.s = PeekS(*Name, -1, #PB_UTF8)
    If EnumNames = ""
        EnumNames = ThisName
    Else
        EnumNames + ", " + ThisName
    EndIf
EndProcedure

; --- CleanupPropertyCallback -----------------------------------------------
; Signature: void(*)(void *userdata, void *value)
Global CleanupFired = 0
Global CleanupUserData.i
Global CleanupValue.i

ProcedureC OnCleanup(*UserData, *Value)
    CleanupFired + 1
    CleanupUserData = *UserData
    CleanupValue    = *Value
EndProcedure


If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        Input()
        End
    EndIf

    PrintN("--- Create / Destroy ---")
    Define Props.l = SDL3::CreateProperties()
    PrintN("CreateProperties:    " + Str(Props) + " (expect non-zero)")

    PrintN("")
    PrintN("--- Typed set / get / type query ---")
    SDL3::SetStringProperty(Props,  "test.name",    "Pure_SDL3")
    SDL3::SetNumberProperty(Props,  "test.count",   42)
    SDL3::SetFloatProperty( Props,  "test.scale",   1.5)
    SDL3::SetBooleanProperty(Props, "test.enabled", #True)
    Define Sentinel = $FEEDBEEF
    SDL3::SetPointerProperty(Props, "test.ptr",     Sentinel)

    PrintN("name (string):       " + SDL3::GetStringProperty(Props, "test.name", "<default>"))
    PrintN("count (number):      " + Str(SDL3::GetNumberProperty(Props, "test.count", -1)))
    PrintN("scale (float):       " + StrF(SDL3::GetFloatProperty(Props, "test.scale", 0.0), 3))
    PrintN("enabled (bool):      " + Str(SDL3::GetBooleanProperty(Props, "test.enabled", #False)))
    PrintN("ptr (pointer):       " + Hex(SDL3::GetPointerProperty(Props, "test.ptr", 0)) + " (expect " + Hex(Sentinel) + ")")

    PrintN("")
    PrintN("--- GetPropertyType ---")
    PrintN("test.name type:      " + Str(SDL3::GetPropertyType(Props, "test.name"))    + " (expect 2 = STRING)")
    PrintN("test.count type:     " + Str(SDL3::GetPropertyType(Props, "test.count"))   + " (expect 3 = NUMBER)")
    PrintN("test.scale type:    " + Str(SDL3::GetPropertyType(Props, "test.scale"))   + " (expect 4 = FLOAT)")
    PrintN("test.enabled type:   " + Str(SDL3::GetPropertyType(Props, "test.enabled")) + " (expect 5 = BOOLEAN)")
    PrintN("test.ptr type:       " + Str(SDL3::GetPropertyType(Props, "test.ptr"))     + " (expect 1 = POINTER)")
    PrintN("nonexistent type:    " + Str(SDL3::GetPropertyType(Props, "test.nope"))    + " (expect 0 = INVALID)")

    PrintN("")
    PrintN("--- Defaults for missing keys ---")
    PrintN("missing string:      '" + SDL3::GetStringProperty(Props, "test.nope", "fallback") + "' (expect fallback)")
    PrintN("missing number:      " + Str(SDL3::GetNumberProperty(Props, "test.nope", -999)) + " (expect -999)")
    PrintN("missing float:       " + StrF(SDL3::GetFloatProperty(Props, "test.nope", 3.14), 2) + " (expect 3.14)")
    PrintN("missing bool:        " + Str(SDL3::GetBooleanProperty(Props, "test.nope", #True)) + " (expect 1)")

    PrintN("")
    PrintN("--- HasProperty / ClearProperty ---")
    PrintN("Has 'test.name':     " + Str(SDL3::HasProperty(Props, "test.name")) + " (expect 1)")
    PrintN("Has 'test.nope':     " + Str(SDL3::HasProperty(Props, "test.nope")) + " (expect 0)")
    SDL3::ClearProperty(Props, "test.name")
    PrintN("After clear, Has:    " + Str(SDL3::HasProperty(Props, "test.name")) + " (expect 0)")

    PrintN("")
    PrintN("--- EnumerateProperties ---")
    EnumCount = 0
    EnumNames = ""
    SDL3::EnumerateProperties(Props, @OnEnumProperty(), 0)
    PrintN("Enumerated " + Str(EnumCount) + " keys (expect 4 - we cleared one)")
    PrintN("  names: " + EnumNames)

    PrintN("")
    PrintN("--- CopyProperties ---")
    Define Props2.l = SDL3::CreateProperties()
    SDL3::CopyProperties(Props, Props2)
    PrintN("Copy succeeded, count in Props2: ")
    EnumCount = 0
    EnumNames = ""
    SDL3::EnumerateProperties(Props2, @OnEnumProperty(), 0)
    PrintN("  enumerated " + Str(EnumCount) + " keys")
    PrintN("  Props2 test.count = " + Str(SDL3::GetNumberProperty(Props2, "test.count", -1)) + " (expect 42)")

    PrintN("")
    PrintN("--- Lock / Unlock ---")
    PrintN("LockProperties:      " + Str(SDL3::LockProperties(Props)) + " (expect 1)")
    SDL3::SetNumberProperty(Props, "test.count", 100)
    PrintN("Set under lock, get: " + Str(SDL3::GetNumberProperty(Props, "test.count", -1)) + " (expect 100)")
    SDL3::UnlockProperties(Props)
    PrintN("Unlocked OK")

    PrintN("")
    PrintN("--- SetPointerPropertyWithCleanup ---")
    Define CleanupSentinel = $C0DECAFE
    Define UserDataSentinel = $D00D
    SDL3::SetPointerPropertyWithCleanup(Props, "test.managed", CleanupSentinel, @OnCleanup(), UserDataSentinel)
    PrintN("Set managed ptr; cleanup not yet fired: " + Str(CleanupFired) + " (expect 0)")

    ; Cleanup fires when the property is replaced, cleared, or the group is destroyed.
    SDL3::ClearProperty(Props, "test.managed")
    PrintN("After ClearProperty, cleanup fired:    " + Str(CleanupFired) + " (expect 1)")
    PrintN("  userdata: " + Hex(CleanupUserData) + " (expect " + Hex(UserDataSentinel) + ")")
    PrintN("  value:    " + Hex(CleanupValue)    + " (expect " + Hex(CleanupSentinel) + ")")

    PrintN("")
    PrintN("--- Global properties ---")
    Define GlobalProps.l = SDL3::GetGlobalProperties()
    PrintN("GetGlobalProperties: " + Str(GlobalProps) + " (expect non-zero)")
    SDL3::SetStringProperty(GlobalProps, "test.global_key", "I survive across calls")
    PrintN("Set then get global: '" + SDL3::GetStringProperty(GlobalProps, "test.global_key", "") + "'")
    SDL3::ClearProperty(GlobalProps, "test.global_key")

    SDL3::DestroyProperties(Props2)
    SDL3::DestroyProperties(Props)

    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
