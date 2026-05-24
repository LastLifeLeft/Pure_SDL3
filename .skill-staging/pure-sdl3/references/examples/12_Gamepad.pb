; ---------------------------------------------------------------------------
;   Smoke test #12 - Gamepad API.
;   Strategy: enumerate physical gamepads (likely none here), then attach a
;   virtual joystick with type=GAMEPAD. SDL auto-creates a default gamepad
;   mapping for virtual joysticks, so we can exercise the full Gamepad layer.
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

    SDL3::Init(SDL3::#SDL_INIT_GAMEPAD)

    PrintN("--- String <-> enum lookups (no device needed) ---")
    PrintN("StringForButton(SOUTH):  '" + SDL3::GetGamepadStringForButton(SDL3::#SDL_GAMEPAD_BUTTON_SOUTH) + "' (expect 'a')")
    PrintN("StringForButton(EAST):   '" + SDL3::GetGamepadStringForButton(SDL3::#SDL_GAMEPAD_BUTTON_EAST)  + "' (expect 'b')")
    PrintN("StringForAxis(LEFTX):    '" + SDL3::GetGamepadStringForAxis(SDL3::#SDL_GAMEPAD_AXIS_LEFTX)     + "' (expect 'leftx')")
    PrintN("StringForType(XBOXONE):  '" + SDL3::GetGamepadStringForType(SDL3::#SDL_GAMEPAD_TYPE_XBOXONE)   + "' (expect 'xboxone')")
    PrintN("ButtonFromString('a'):   " + Str(SDL3::GetGamepadButtonFromString("a")) + " (expect 0 = SOUTH)")
    PrintN("AxisFromString('rightx'): " + Str(SDL3::GetGamepadAxisFromString("rightx")) + " (expect 2 = RIGHTX)")
    PrintN("TypeFromString('ps5'):   " + Str(SDL3::GetGamepadTypeFromString("ps5")) + " (expect 6 = PS5)")
    PrintN("Invalid string:          " + Str(SDL3::GetGamepadButtonFromString("notabutton")) + " (expect -1 = INVALID)")

    PrintN("")
    PrintN("--- Button label lookup for type ---")
    PrintN("XBOXONE SOUTH label: " + Str(SDL3::GetGamepadButtonLabelForType(SDL3::#SDL_GAMEPAD_TYPE_XBOXONE, SDL3::#SDL_GAMEPAD_BUTTON_SOUTH)) + " (expect 1 = A)")
    PrintN("PS5 SOUTH label:     " + Str(SDL3::GetGamepadButtonLabelForType(SDL3::#SDL_GAMEPAD_TYPE_PS5,     SDL3::#SDL_GAMEPAD_BUTTON_SOUTH)) + " (expect 5 = CROSS)")
    PrintN("NS Pro NORTH label:  " + Str(SDL3::GetGamepadButtonLabelForType(SDL3::#SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO, SDL3::#SDL_GAMEPAD_BUTTON_NORTH)))

    PrintN("")
    PrintN("--- SDL_GamepadBinding struct size ---")
    PrintN("SizeOf(SDL_GamepadBinding): " + Str(SizeOf(SDL3::SDL_GamepadBinding)) + " (expect 32)")

    PrintN("")
    PrintN("--- Physical gamepads ---")
    PrintN("HasGamepad: " + Str(SDL3::HasGamepad()))
    Define GCount.l = 0
    Define *GList = SDL3::GetGamepads(@GCount)
    PrintN("GetGamepads count: " + Str(GCount))
    If *GList And GCount > 0
        SDL3::FreeMem(*GList)
    EndIf

    PrintN("")
    PrintN("--- Attach a virtual joystick as a gamepad ---")
    Define Desc.SDL3::SDL_VirtualJoystickDesc
    Desc\version    = SizeOf(SDL3::SDL_VirtualJoystickDesc)
    Desc\type       = SDL3::#SDL_JOYSTICK_TYPE_GAMEPAD
    Desc\vendor_id  = $1234
    Desc\product_id = $ABCD
    Desc\naxes      = SDL3::#SDL_GAMEPAD_AXIS_COUNT
    Desc\nbuttons   = SDL3::#SDL_GAMEPAD_BUTTON_COUNT
    Define *Name = AllocateMemory(64)
    PokeS(*Name, "Pure_SDL3 Test Pad", -1, #PB_UTF8)
    Desc\name = *Name

    Define VID.l = SDL3::AttachVirtualJoystick(@Desc)
    PrintN("Virtual joystick ID: " + Str(VID))
    PrintN("IsGamepad(VID):      " + Str(SDL3::IsGamepad(VID)) + " (expect 1 - SDL auto-creates a gamepad mapping)")

    If SDL3::IsGamepad(VID)
        PrintN("")
        PrintN("--- Gamepad properties by ID ---")
        PrintN("Name:        '" + SDL3::GetGamepadNameForID(VID) + "'")
        PrintN("Vendor:       " + Hex(SDL3::GetGamepadVendorForID(VID))   + " (expect 1234)")
        PrintN("Product:      " + Hex(SDL3::GetGamepadProductForID(VID))  + " (expect ABCD)")
        PrintN("Type:         " + Str(SDL3::GetGamepadTypeForID(VID))     + " (expect non-zero gamepad type)")
        PrintN("RealType:     " + Str(SDL3::GetRealGamepadTypeForID(VID)))

        Define GID.SDL3::SDL_GUID
        SDL3::GetGamepadGUIDForID(VID, @GID)
        Define GUIDHex.s = "", I
        For I = 0 To 15
            GUIDHex + RSet(Hex(GID\data[I]), 2, "0")
        Next
        PrintN("GUID:         " + GUIDHex)

        PrintN("")
        PrintN("--- Open + query the gamepad ---")
        Define *G = SDL3::OpenGamepad(VID)
        PrintN("OpenGamepad:    " + Hex(*G))
        If *G
            PrintN("GetID:          " + Str(SDL3::GetGamepadID(*G)) + " (expect " + Str(VID) + ")")
            PrintN("GetName:        '" + SDL3::GetGamepadName(*G) + "'")
            PrintN("Connected:      " + Str(SDL3::GamepadConnected(*G)))
            PrintN("Type:           " + Str(SDL3::GetGamepadType(*G)))

            PrintN("Mapping string: '" + SDL3::GetGamepadMapping(*G) + "'")

            PrintN("HasAxis(LEFTX):     " + Str(SDL3::GamepadHasAxis(*G, SDL3::#SDL_GAMEPAD_AXIS_LEFTX)))
            PrintN("HasButton(SOUTH):   " + Str(SDL3::GamepadHasButton(*G, SDL3::#SDL_GAMEPAD_BUTTON_SOUTH)))
            PrintN("HasButton(GUIDE):   " + Str(SDL3::GamepadHasButton(*G, SDL3::#SDL_GAMEPAD_BUTTON_GUIDE)))

            ; Drive virtual state through the underlying joystick, then read back via gamepad layer
            Define *J = SDL3::GetGamepadJoystick(*G)
            PrintN("GetGamepadJoystick: " + Hex(*J) + " (expect non-zero)")
            If *J
                SDL3::SetJoystickVirtualAxis(*J, SDL3::#SDL_GAMEPAD_AXIS_LEFTX, 20000)
                SDL3::SetJoystickVirtualAxis(*J, SDL3::#SDL_GAMEPAD_AXIS_RIGHTY, -10000)
                SDL3::SetJoystickVirtualButton(*J, SDL3::#SDL_GAMEPAD_BUTTON_SOUTH, #True)
                SDL3::SetJoystickVirtualButton(*J, SDL3::#SDL_GAMEPAD_BUTTON_START, #True)
                SDL3::UpdateGamepads()

                PrintN("Axis LEFTX:         " + Str(SDL3::GetGamepadAxis(*G, SDL3::#SDL_GAMEPAD_AXIS_LEFTX))  + " (expect 20000)")
                PrintN("Axis RIGHTY:        " + Str(SDL3::GetGamepadAxis(*G, SDL3::#SDL_GAMEPAD_AXIS_RIGHTY)) + " (expect -10000)")
                PrintN("Button SOUTH:       " + Str(SDL3::GetGamepadButton(*G, SDL3::#SDL_GAMEPAD_BUTTON_SOUTH)) + " (expect 1)")
                PrintN("Button START:       " + Str(SDL3::GetGamepadButton(*G, SDL3::#SDL_GAMEPAD_BUTTON_START)) + " (expect 1)")
                PrintN("Button NORTH (off): " + Str(SDL3::GetGamepadButton(*G, SDL3::#SDL_GAMEPAD_BUTTON_NORTH)) + " (expect 0)")

                ; Button labels for this gamepad
                PrintN("Label of SOUTH on this pad: " + Str(SDL3::GetGamepadButtonLabel(*G, SDL3::#SDL_GAMEPAD_BUTTON_SOUTH)))
            EndIf

            PrintN("")
            PrintN("--- GetGamepadBindings ---")
            Define BCount.l = 0
            Define *Bindings = SDL3::GetGamepadBindings(*G, @BCount)
            PrintN("Bindings count:     " + Str(BCount))
            If *Bindings And BCount > 0
                ; *Bindings is SDL_GamepadBinding ** - array of pointers to bindings
                Define *FirstBinding.SDL3::SDL_GamepadBinding = PeekI(*Bindings)
                If *FirstBinding
                    PrintN("First binding:    input_type=" + Str(*FirstBinding\input_type) +
                           " input[0]=" + Str(*FirstBinding\input[0]) +
                           " output_type=" + Str(*FirstBinding\output_type) +
                           " output[0]=" + Str(*FirstBinding\output[0]))
                EndIf
                SDL3::FreeMem(*Bindings)
            EndIf

            SDL3::CloseGamepad(*G)
        EndIf
    EndIf

    SDL3::DetachVirtualJoystick(VID)
    FreeMemory(*Name)

    PrintN("")
    PrintN("--- Events / Update ---")
    PrintN("GamepadEventsEnabled: " + Str(SDL3::GamepadEventsEnabled()))
    SDL3::UpdateGamepads()
    PrintN("UpdateGamepads: did not crash")

    SDL3::Quit()
    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
