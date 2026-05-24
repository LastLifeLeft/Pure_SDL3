; ---------------------------------------------------------------------------
;   Smoke test #8 - Event union layout (Phase B).
;   Verifies the SDL_Event union packs exactly 128 bytes and every variant's
;   16-byte common header overlaps correctly. For each major variant, write
;   distinctive values and read them back through the union.
;
;   Layout verification is local (no SDL involvement) - real-world events come
;   later when Video / Keyboard / Mouse are wrapped.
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

    PrintN("--- Union size sanity ---")
    PrintN("SizeOf(SDL_Event):   " + Str(SizeOf(SDL3::SDL_Event)) + " (expect 128)")

    PrintN("")
    PrintN("--- Per-variant sizes ---")
    PrintN("SDL_CommonEvent:               " + Str(SizeOf(SDL3::SDL_CommonEvent)) + " (expect 16)")
    PrintN("SDL_DisplayEvent:              " + Str(SizeOf(SDL3::SDL_DisplayEvent)))
    PrintN("SDL_WindowEvent:               " + Str(SizeOf(SDL3::SDL_WindowEvent)))
    PrintN("SDL_KeyboardDeviceEvent:       " + Str(SizeOf(SDL3::SDL_KeyboardDeviceEvent)))
    PrintN("SDL_KeyboardEvent:             " + Str(SizeOf(SDL3::SDL_KeyboardEvent)))
    PrintN("SDL_TextEditingEvent:          " + Str(SizeOf(SDL3::SDL_TextEditingEvent)))
    PrintN("SDL_TextEditingCandidatesEvent: " + Str(SizeOf(SDL3::SDL_TextEditingCandidatesEvent)))
    PrintN("SDL_TextInputEvent:            " + Str(SizeOf(SDL3::SDL_TextInputEvent)))
    PrintN("SDL_MouseDeviceEvent:          " + Str(SizeOf(SDL3::SDL_MouseDeviceEvent)))
    PrintN("SDL_MouseMotionEvent:          " + Str(SizeOf(SDL3::SDL_MouseMotionEvent)))
    PrintN("SDL_MouseButtonEvent:          " + Str(SizeOf(SDL3::SDL_MouseButtonEvent)))
    PrintN("SDL_MouseWheelEvent:           " + Str(SizeOf(SDL3::SDL_MouseWheelEvent)))
    PrintN("SDL_JoyDeviceEvent:            " + Str(SizeOf(SDL3::SDL_JoyDeviceEvent)))
    PrintN("SDL_JoyAxisEvent:              " + Str(SizeOf(SDL3::SDL_JoyAxisEvent)))
    PrintN("SDL_JoyBallEvent:              " + Str(SizeOf(SDL3::SDL_JoyBallEvent)))
    PrintN("SDL_JoyHatEvent:               " + Str(SizeOf(SDL3::SDL_JoyHatEvent)))
    PrintN("SDL_JoyButtonEvent:            " + Str(SizeOf(SDL3::SDL_JoyButtonEvent)))
    PrintN("SDL_JoyBatteryEvent:           " + Str(SizeOf(SDL3::SDL_JoyBatteryEvent)))
    PrintN("SDL_GamepadDeviceEvent:        " + Str(SizeOf(SDL3::SDL_GamepadDeviceEvent)))
    PrintN("SDL_GamepadAxisEvent:          " + Str(SizeOf(SDL3::SDL_GamepadAxisEvent)))
    PrintN("SDL_GamepadButtonEvent:        " + Str(SizeOf(SDL3::SDL_GamepadButtonEvent)))
    PrintN("SDL_GamepadTouchpadEvent:      " + Str(SizeOf(SDL3::SDL_GamepadTouchpadEvent)))
    PrintN("SDL_GamepadSensorEvent:        " + Str(SizeOf(SDL3::SDL_GamepadSensorEvent)))
    PrintN("SDL_GamepadCapSenseEvent:      " + Str(SizeOf(SDL3::SDL_GamepadCapSenseEvent)))
    PrintN("SDL_AudioDeviceEvent:          " + Str(SizeOf(SDL3::SDL_AudioDeviceEvent)))
    PrintN("SDL_CameraDeviceEvent:         " + Str(SizeOf(SDL3::SDL_CameraDeviceEvent)))
    PrintN("SDL_SensorEvent:               " + Str(SizeOf(SDL3::SDL_SensorEvent)))
    PrintN("SDL_QuitEvent:                 " + Str(SizeOf(SDL3::SDL_QuitEvent)))
    PrintN("SDL_UserEvent:                 " + Str(SizeOf(SDL3::SDL_UserEvent)))
    PrintN("SDL_TouchFingerEvent:          " + Str(SizeOf(SDL3::SDL_TouchFingerEvent)))
    PrintN("SDL_PinchFingerEvent:          " + Str(SizeOf(SDL3::SDL_PinchFingerEvent)))
    PrintN("SDL_PenProximityEvent:         " + Str(SizeOf(SDL3::SDL_PenProximityEvent)))
    PrintN("SDL_PenTouchEvent:             " + Str(SizeOf(SDL3::SDL_PenTouchEvent)))
    PrintN("SDL_PenMotionEvent:            " + Str(SizeOf(SDL3::SDL_PenMotionEvent)))
    PrintN("SDL_PenButtonEvent:            " + Str(SizeOf(SDL3::SDL_PenButtonEvent)))
    PrintN("SDL_PenAxisEvent:              " + Str(SizeOf(SDL3::SDL_PenAxisEvent)))
    PrintN("SDL_RenderEvent:               " + Str(SizeOf(SDL3::SDL_RenderEvent)))
    PrintN("SDL_DropEvent:                 " + Str(SizeOf(SDL3::SDL_DropEvent)))
    PrintN("SDL_ClipboardEvent:            " + Str(SizeOf(SDL3::SDL_ClipboardEvent)))

    PrintN("")
    PrintN("--- Common-header overlap (all variants share offsets 0..15) ---")
    Define E.SDL3::SDL_Event
    E\type = SDL3::#SDL_EVENT_KEY_DOWN
    E\common\timestamp = $1122334455667788

    PrintN("event\\type:                     " + Hex(E\type) + " (expect 300 = KEY_DOWN)")
    PrintN("event\\common\\type:             " + Hex(E\common\type) + " (expect 300)")
    PrintN("event\\key\\type:                " + Hex(E\key\type) + " (expect 300)")
    PrintN("event\\motion\\type:             " + Hex(E\motion\type) + " (expect 300)")
    PrintN("event\\drop\\type:               " + Hex(E\drop\type) + " (expect 300)")
    PrintN("event\\common\\timestamp:        " + Hex(E\common\timestamp) + " (expect 1122334455667788)")
    PrintN("event\\key\\timestamp:           " + Hex(E\key\timestamp) + " (expect same)")
    PrintN("event\\sensor\\timestamp:        " + Hex(E\sensor\timestamp) + " (expect same)")

    PrintN("")
    PrintN("--- Keyboard event field roundtrip ---")
    Define EK.SDL3::SDL_Event
    EK\key\type     = SDL3::#SDL_EVENT_KEY_DOWN
    EK\key\windowID = $11111111
    EK\key\which    = $22222222
    EK\key\scancode = $33333333
    EK\key\key      = $44444444
    EK\key\keymod   = $5555
    EK\key\raw      = $6666
    EK\key\down     = 1
    EK\key\repeat   = 0
    PrintN("scancode: " + Hex(EK\key\scancode) + " (expect 33333333)")
    PrintN("key:      " + Hex(EK\key\key)      + " (expect 44444444)")
    PrintN("keymod:   " + Hex(EK\key\keymod)   + " (expect 5555)")
    PrintN("raw:      " + Hex(EK\key\raw)      + " (expect 6666)")
    PrintN("down:     " + Str(EK\key\down)     + "  repeat: " + Str(EK\key\repeat))
    ; Common header must not have been disturbed
    PrintN("common\\type still:              " + Hex(EK\common\type) + " (expect 300)")

    PrintN("")
    PrintN("--- Mouse motion field roundtrip ---")
    Define EM.SDL3::SDL_Event
    EM\motion\type     = SDL3::#SDL_EVENT_MOUSE_MOTION
    EM\motion\windowID = $AAAAAAAA
    EM\motion\which    = $BBBBBBBB
    EM\motion\state    = $CCCCCCCC
    EM\motion\x        = 100.5
    EM\motion\y        = 200.25
    EM\motion\xrel     = -3.5
    EM\motion\yrel     = 4.0
    PrintN("x/y:      " + StrF(EM\motion\x, 2) + ", " + StrF(EM\motion\y, 2) + " (expect 100.50, 200.25)")
    PrintN("xrel/yrel: " + StrF(EM\motion\xrel, 2) + ", " + StrF(EM\motion\yrel, 2) + " (expect -3.50, 4.00)")
    PrintN("state:    " + Hex(EM\motion\state) + " (expect CCCCCCCC)")

    PrintN("")
    PrintN("--- Mouse wheel field roundtrip ---")
    Define EW.SDL3::SDL_Event
    EW\wheel\type      = SDL3::#SDL_EVENT_MOUSE_WHEEL
    EW\wheel\x         = 0.5
    EW\wheel\y         = -1.5
    EW\wheel\direction = 1  ; SDL_MOUSEWHEEL_FLIPPED
    EW\wheel\mouse_x   = 320.0
    EW\wheel\mouse_y   = 240.0
    EW\wheel\integer_x = 0
    EW\wheel\integer_y = -1
    PrintN("scroll x/y:    " + StrF(EW\wheel\x, 2) + ", " + StrF(EW\wheel\y, 2) + " (expect 0.50, -1.50)")
    PrintN("mouse x/y:     " + StrF(EW\wheel\mouse_x, 1) + ", " + StrF(EW\wheel\mouse_y, 1))
    PrintN("integer x/y:   " + Str(EW\wheel\integer_x) + ", " + Str(EW\wheel\integer_y))
    PrintN("direction:     " + Str(EW\wheel\direction))

    PrintN("")
    PrintN("--- Joystick axis (mixed 8/16-bit fields with padding) ---")
    Define EJ.SDL3::SDL_Event
    EJ\jaxis\type  = SDL3::#SDL_EVENT_JOYSTICK_AXIS_MOTION
    EJ\jaxis\which = $77777777
    EJ\jaxis\axis  = 3
    EJ\jaxis\value = -16384
    PrintN("axis:    " + Str(EJ\jaxis\axis)  + " (expect 3)")
    PrintN("value:   " + Str(EJ\jaxis\value) + " (expect -16384, signed Sint16)")
    PrintN("which:   " + Hex(EJ\jaxis\which))

    PrintN("")
    PrintN("--- Gamepad sensor (float array) ---")
    Define EGS.SDL3::SDL_Event
    EGS\gsensor\type = SDL3::#SDL_EVENT_GAMEPAD_SENSOR_UPDATE
    EGS\gsensor\sensor = 1
    EGS\gsensor\data[0] = 9.81
    EGS\gsensor\data[1] = -1.23
    EGS\gsensor\data[2] = 4.56
    EGS\gsensor\sensor_timestamp = $DEADBEEFCAFEBABE
    PrintN("data[0..2]:        " + StrF(EGS\gsensor\data[0], 2) + ", " + StrF(EGS\gsensor\data[1], 2) + ", " + StrF(EGS\gsensor\data[2], 2))
    PrintN("sensor_timestamp:  " + Hex(EGS\gsensor\sensor_timestamp))

    PrintN("")
    PrintN("--- Touch finger (Uint64 IDs + floats) ---")
    Define ET.SDL3::SDL_Event
    ET\tfinger\type     = SDL3::#SDL_EVENT_FINGER_DOWN
    ET\tfinger\touchID  = $1111111122222222
    ET\tfinger\fingerID = $3333333344444444
    ET\tfinger\x = 0.5
    ET\tfinger\y = 0.75
    ET\tfinger\dx = 0.01
    ET\tfinger\dy = -0.02
    ET\tfinger\pressure = 0.9
    ET\tfinger\windowID = $99999999
    PrintN("touchID:  " + Hex(ET\tfinger\touchID))
    PrintN("fingerID: " + Hex(ET\tfinger\fingerID))
    PrintN("xy:       " + StrF(ET\tfinger\x, 2) + ", " + StrF(ET\tfinger\y, 2))
    PrintN("dxdy:     " + StrF(ET\tfinger\dx, 2) + ", " + StrF(ET\tfinger\dy, 2))
    PrintN("pressure: " + StrF(ET\tfinger\pressure, 2))
    PrintN("windowID: " + Hex(ET\tfinger\windowID))

    PrintN("")
    PrintN("--- Push/Poll roundtrip with a fully populated USER event ---")
    SDL3::Init(SDL3::#SDL_INIT_EVENTS)
    Define UType.l = SDL3::RegisterEvents(1)
    Define EU.SDL3::SDL_Event
    EU\user\type = UType
    EU\user\windowID = $5A5A5A5A
    EU\user\code = -777
    EU\user\data1 = $AABBCCDD
    EU\user\data2 = $11223344
    SDL3::PushEvent(@EU)
    Define EIn.SDL3::SDL_Event
    SDL3::PollEvent(@EIn)
    PrintN("type:        " + Str(EIn\user\type)     + " (expect " + Str(UType) + ")")
    PrintN("windowID:    " + Hex(EIn\user\windowID))
    PrintN("code:        " + Str(EIn\user\code)     + " (expect -777, negative survives Sint32)")
    PrintN("data1:       " + Hex(EIn\user\data1))
    PrintN("data2:       " + Hex(EIn\user\data2))

    SDL3::Quit()
    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
