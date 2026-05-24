; ---------------------------------------------------------------------------
;   Smoke test #11 - Joystick API.
;   Phase 1: enumerate physical joysticks (if any).
;   Phase 2: attach a VIRTUAL joystick - lets us exercise the full lifecycle,
;            state setters/getters, GUID, rumble, LED, etc. without any
;            real hardware. SDL ships a built-in virtual joystick backend.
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

    SDL3::Init(SDL3::#SDL_INIT_JOYSTICK)

    PrintN("--- Physical joystick enumeration ---")
    PrintN("HasJoystick:           " + Str(SDL3::HasJoystick()))
    Define JCount.l = 0
    Define *JList = SDL3::GetJoysticks(@JCount)
    PrintN("GetJoysticks count:    " + Str(JCount))
    Define I
    If *JList And JCount > 0
        For I = 0 To JCount - 1
            Define JId.l = PeekL(*JList + I * 4)
            PrintN("  [" + Str(I) + "] id=" + Str(JId) +
                   "  name='" + SDL3::GetJoystickNameForID(JId) + "'" +
                   "  type=" + Str(SDL3::GetJoystickTypeForID(JId)) +
                   "  vid=" + Hex(SDL3::GetJoystickVendorForID(JId)) +
                   "  pid=" + Hex(SDL3::GetJoystickProductForID(JId)))
        Next
        SDL3::FreeMem(*JList)
    EndIf

    PrintN("")
    PrintN("--- Hat constants spot check ---")
    PrintN("HAT_CENTERED:  " + Hex(SDL3::#SDL_HAT_CENTERED)  + " (expect 0)")
    PrintN("HAT_UP:        " + Hex(SDL3::#SDL_HAT_UP)        + " (expect 1)")
    PrintN("HAT_RIGHTUP:   " + Hex(SDL3::#SDL_HAT_RIGHTUP)   + " (expect 3 = $2|$1)")
    PrintN("HAT_LEFTDOWN:  " + Hex(SDL3::#SDL_HAT_LEFTDOWN)  + " (expect C = $8|$4)")

    PrintN("")
    PrintN("--- Axis bounds ---")
    PrintN("AXIS_MIN: " + Str(SDL3::#SDL_JOYSTICK_AXIS_MIN) + " (expect -32768)")
    PrintN("AXIS_MAX: " + Str(SDL3::#SDL_JOYSTICK_AXIS_MAX) + " (expect 32767)")

    PrintN("")
    PrintN("--- SDL_GUID struct + VirtualJoystickDesc sizes ---")
    PrintN("SizeOf(SDL_GUID):                  " + Str(SizeOf(SDL3::SDL_GUID)) + " (expect 16)")
    PrintN("SizeOf(SDL_VirtualJoystickTouchpadDesc): " + Str(SizeOf(SDL3::SDL_VirtualJoystickTouchpadDesc)) + " (expect 8)")
    PrintN("SizeOf(SDL_VirtualJoystickSensorDesc):   " + Str(SizeOf(SDL3::SDL_VirtualJoystickSensorDesc)))
    PrintN("SizeOf(SDL_VirtualJoystickDesc):         " + Str(SizeOf(SDL3::SDL_VirtualJoystickDesc)))

    PrintN("")
    PrintN("--- Attach a virtual joystick ---")
    Define Desc.SDL3::SDL_VirtualJoystickDesc
    Desc\version    = SizeOf(SDL3::SDL_VirtualJoystickDesc)
    Desc\type       = SDL3::#SDL_JOYSTICK_TYPE_GAMEPAD
    Desc\vendor_id  = $1234
    Desc\product_id = $5678
    Desc\naxes      = 4
    Desc\nbuttons   = 8
    Desc\nhats      = 1
    Define *Name = AllocateMemory(64)
    PokeS(*Name, "Pure_SDL3 Virtual Stick", -1, #PB_UTF8)
    Desc\name = *Name

    Define VirtualID.l = SDL3::AttachVirtualJoystick(@Desc)
    PrintN("AttachVirtualJoystick returned ID: " + Str(VirtualID) + " (expect non-zero)")
    If VirtualID = 0
        PrintN("Error: " + SDL3::GetError())
    Else
        PrintN("IsJoystickVirtual: " + Str(SDL3::IsJoystickVirtual(VirtualID)) + " (expect 1)")
        PrintN("Name from ID:       '" + SDL3::GetJoystickNameForID(VirtualID) + "'")
        PrintN("Vendor:              " + Hex(SDL3::GetJoystickVendorForID(VirtualID)) + " (expect 1234)")
        PrintN("Product:             " + Hex(SDL3::GetJoystickProductForID(VirtualID)) + " (expect 5678)")
        PrintN("Type:                " + Str(SDL3::GetJoystickTypeForID(VirtualID)) + " (expect 1 = GAMEPAD)")

        Define MyGUID.SDL3::SDL_GUID
        SDL3::GetJoystickGUIDForID(VirtualID, @MyGUID)
        Define GUIDHex.s = ""
        For I = 0 To 15
            GUIDHex + RSet(Hex(MyGUID\data[I]), 2, "0")
        Next
        PrintN("GUID:                " + GUIDHex)

        PrintN("")
        PrintN("--- Open + state setters/getters via virtual ---")
        Define *J = SDL3::OpenJoystick(VirtualID)
        PrintN("OpenJoystick:        " + Hex(*J))
        If *J
            PrintN("GetJoystickID:       " + Str(SDL3::GetJoystickID(*J)) + " (expect " + Str(VirtualID) + ")")
            PrintN("Name from handle:    '" + SDL3::GetJoystickName(*J) + "'")
            PrintN("Connected:           " + Str(SDL3::JoystickConnected(*J)))
            PrintN("NumAxes:             " + Str(SDL3::GetNumJoystickAxes(*J))    + " (expect 4)")
            PrintN("NumButtons:          " + Str(SDL3::GetNumJoystickButtons(*J)) + " (expect 8)")
            PrintN("NumHats:             " + Str(SDL3::GetNumJoystickHats(*J))    + " (expect 1)")

            ; Drive virtual state and verify it reads back after a Pump+Update
            SDL3::SetJoystickVirtualAxis(*J, 0, 12345)
            SDL3::SetJoystickVirtualAxis(*J, 1, -16000)
            SDL3::SetJoystickVirtualButton(*J, 3, #True)
            SDL3::SetJoystickVirtualHat(*J, 0, SDL3::#SDL_HAT_RIGHTUP)
            SDL3::UpdateJoysticks()

            PrintN("Axis 0:              " + Str(SDL3::GetJoystickAxis(*J, 0)) + " (expect 12345)")
            PrintN("Axis 1:              " + Str(SDL3::GetJoystickAxis(*J, 1)) + " (expect -16000)")
            PrintN("Button 3:            " + Str(SDL3::GetJoystickButton(*J, 3)) + " (expect 1)")
            PrintN("Button 0:            " + Str(SDL3::GetJoystickButton(*J, 0)) + " (expect 0)")
            PrintN("Hat 0:               " + Hex(SDL3::GetJoystickHat(*J, 0)) + " (expect 3 = RIGHTUP)")

            ; Release button, re-test
            SDL3::SetJoystickVirtualButton(*J, 3, #False)
            SDL3::UpdateJoysticks()
            PrintN("Button 3 after up:   " + Str(SDL3::GetJoystickButton(*J, 3)) + " (expect 0)")

            SDL3::CloseJoystick(*J)
        EndIf

        PrintN("")
        PrintN("--- Detach ---")
        PrintN("DetachVirtualJoystick: " + Str(SDL3::DetachVirtualJoystick(VirtualID)) + " (expect 1)")
        PrintN("IsJoystickVirtual after detach: " + Str(SDL3::IsJoystickVirtual(VirtualID)) + " (expect 0)")
    EndIf

    FreeMemory(*Name)

    PrintN("")
    PrintN("--- Events enabled flag ---")
    PrintN("JoystickEventsEnabled (initial): " + Str(SDL3::JoystickEventsEnabled()))
    SDL3::SetJoystickEventsEnabled(#False)
    PrintN("After disable:                   " + Str(SDL3::JoystickEventsEnabled()) + " (expect 0)")
    SDL3::SetJoystickEventsEnabled(#True)
    PrintN("After re-enable:                 " + Str(SDL3::JoystickEventsEnabled()) + " (expect 1)")

    PrintN("")
    PrintN("--- Lock/Unlock ---")
    SDL3::LockJoysticks()
    PrintN("LockJoysticks: did not crash")
    SDL3::UnlockJoysticks()
    PrintN("UnlockJoysticks: did not crash")

    SDL3::Quit()
    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
