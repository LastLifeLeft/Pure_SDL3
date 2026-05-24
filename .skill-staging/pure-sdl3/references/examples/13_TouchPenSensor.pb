; ---------------------------------------------------------------------------
;   Smoke test #13 - Touch + Pen + Sensor (final Input slice).
;   These devices are rare on a typical desktop; this test mostly verifies
;   enumeration doesn't crash, the enums + special IDs hold correct values,
;   and SDL_Finger struct size is right.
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

    SDL3::Init(SDL3::#SDL_INIT_EVENTS | SDL3::#SDL_INIT_SENSOR)

    PrintN("--- Touch device enumeration ---")
    Define TCount.l = 0
    Define *TList = SDL3::GetTouchDevices(@TCount)
    PrintN("GetTouchDevices count: " + Str(TCount))
    Define I
    If *TList And TCount > 0
        For I = 0 To TCount - 1
            Define TID.q = PeekQ(*TList + I * 8)   ; SDL_TouchID = Uint64
            PrintN("  [" + Str(I) + "] id=" + Str(TID) +
                   "  name='" + SDL3::GetTouchDeviceName(TID) + "'" +
                   "  type=" + Str(SDL3::GetTouchDeviceType(TID)))
        Next
        SDL3::FreeMem(*TList)
    EndIf

    PrintN("")
    PrintN("--- SDL_Finger struct size ---")
    PrintN("SizeOf(SDL_Finger): " + Str(SizeOf(SDL3::SDL_Finger)) + " (expect 24 - 20 payload + 4 trailing pad to keep Uint64 aligned)")

    PrintN("")
    PrintN("--- Special touch/mouse IDs ---")
    PrintN("MOUSE_TOUCHID (Uint64 -1): " + Hex(SDL3::#SDL_MOUSE_TOUCHID) + " (expect FFFFFFFFFFFFFFFF)")
    PrintN("PEN_TOUCHID   (Uint64 -2): " + Hex(SDL3::#SDL_PEN_TOUCHID)   + " (expect FFFFFFFFFFFFFFFE)")
    PrintN("TOUCH_MOUSEID (Uint32 -1): " + Hex(SDL3::#SDL_TOUCH_MOUSEID) + " (expect FFFFFFFF)")
    PrintN("PEN_MOUSEID   (Uint32 -2): " + Hex(SDL3::#SDL_PEN_MOUSEID)   + " (expect FFFFFFFE)")

    PrintN("")
    PrintN("--- Pen axis + input flag constants ---")
    PrintN("PEN_AXIS_PRESSURE: " + Str(SDL3::#SDL_PEN_AXIS_PRESSURE) + " (expect 0)")
    PrintN("PEN_AXIS_COUNT:    " + Str(SDL3::#SDL_PEN_AXIS_COUNT)    + " (expect 7)")
    PrintN("PEN_INPUT_DOWN:    " + Hex(SDL3::#SDL_PEN_INPUT_DOWN)        + " (expect 1)")
    PrintN("PEN_INPUT_BUTTON_3: " + Hex(SDL3::#SDL_PEN_INPUT_BUTTON_3)   + " (expect 8)")
    PrintN("PEN_INPUT_ERASER_TIP: " + Hex(SDL3::#SDL_PEN_INPUT_ERASER_TIP) + " (expect 40000000)")
    PrintN("GetPenDeviceType(999) (invalid): " + Str(SDL3::GetPenDeviceType(999)) + " (expect -1 = INVALID)")

    PrintN("")
    PrintN("--- Sensor enumeration ---")
    Define SCount.l = 0
    Define *SList = SDL3::GetSensors(@SCount)
    PrintN("GetSensors count: " + Str(SCount))
    If *SList And SCount > 0
        For I = 0 To SCount - 1
            Define SID.l = PeekL(*SList + I * 4)
            PrintN("  [" + Str(I) + "] id=" + Str(SID) +
                   "  name='" + SDL3::GetSensorNameForID(SID) + "'" +
                   "  type=" + Str(SDL3::GetSensorTypeForID(SID)))
        Next
        SDL3::FreeMem(*SList)
    EndIf

    PrintN("")
    PrintN("--- Sensor constants spot check ---")
    PrintN("SENSOR_INVALID: " + Str(SDL3::#SDL_SENSOR_INVALID) + " (expect -1)")
    PrintN("SENSOR_ACCEL:   " + Str(SDL3::#SDL_SENSOR_ACCEL)   + " (expect 1)")
    PrintN("SENSOR_GYRO:    " + Str(SDL3::#SDL_SENSOR_GYRO)    + " (expect 2)")
    PrintN("SENSOR_COUNT:   " + Str(SDL3::#SDL_SENSOR_COUNT)   + " (expect 7)")
    PrintN("STANDARD_GRAVITY (m/s^2): " + StrF(SDL3::SDL_STANDARD_GRAVITY, 5) + " (expect 9.80665)")

    PrintN("")
    PrintN("--- UpdateSensors (no-op without devices) ---")
    SDL3::UpdateSensors()
    PrintN("UpdateSensors: did not crash")

    SDL3::Quit()
    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
