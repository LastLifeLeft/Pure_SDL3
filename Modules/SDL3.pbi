; ===========================================================================
;   Pure_SDL3 - PureBasic wrapper for SDL 3
;   https://wiki.libsdl.org/SDL3/
;
;   Binding strategy:
;     - PrototypeC (SDL uses SDLCALL = cdecl)
;     - OpenLibrary + GetFunction at runtime
;     - p-utf8 pseudotype marshals .s strings to UTF-8 for const char * params
;     - PeekS(..., -1, #PB_UTF8) for const char * returns
;
;   Constants keep their SDL_ prefix so the wiki maps 1:1
;   (e.g. SDL3::#SDL_INIT_VIDEO).
;   Procedure names drop the SDL_ prefix since SDL3:: already namespaces them.
;
;   Categories implemented so far:
;     - Error           SDL_error.h
;     - Version         SDL_version.h
;     - Init            SDL_init.h
;     - Hints           SDL_hints.h
;     - Log             SDL_log.h
;     - Properties      SDL_properties.h
;     - Assert          SDL_assert.h (runtime API only - the C macros aren't portable to PB)
;     - Events          SDL_events.h  (Phase B: full sub-event union)
;     - Scancode        SDL_scancode.h (constants only)
;     - Keycode         SDL_keycode.h  (constants + Keymod flags)
;     - Keyboard        SDL_keyboard.h
;     - Mouse           SDL_mouse.h
;     - SDL_free        SDL_stdinc.h   (frees SDL-allocated arrays like GetKeyboards/GetMice)
;     - Joystick        SDL_joystick.h
;     - Gamepad         SDL_gamepad.h
;     - Touch           SDL_touch.h
;     - Pen             SDL_pen.h    (constants + GetPenDeviceType; events already in Phase B)
;     - Sensor          SDL_sensor.h
; ===========================================================================

DeclareModule SDL3
    EnableExplicit

    ;{ Library management
    Declare.b LoadLibrary(LibraryPath.s = "SDL3.dll")
    Declare   UnloadLibrary()
    Declare.b IsLoaded()
    ;}

    ;{ Init flags (SDL_init.h - SDL_InitFlags)
    #SDL_INIT_AUDIO    = $00000010   ; implies SDL_INIT_EVENTS
    #SDL_INIT_VIDEO    = $00000020   ; implies SDL_INIT_EVENTS; must be initialized on the main thread
    #SDL_INIT_JOYSTICK = $00000200   ; implies SDL_INIT_EVENTS
    #SDL_INIT_HAPTIC   = $00001000
    #SDL_INIT_GAMEPAD  = $00002000   ; implies SDL_INIT_JOYSTICK
    #SDL_INIT_EVENTS   = $00004000
    #SDL_INIT_SENSOR   = $00008000   ; implies SDL_INIT_EVENTS
    #SDL_INIT_CAMERA   = $00010000   ; implies SDL_INIT_EVENTS
    ;}

    ;{ App metadata property names (SDL_init.h - keys for SetAppMetadataProperty)
    #SDL_PROP_APP_METADATA_NAME_STRING       = "SDL.app.metadata.name"
    #SDL_PROP_APP_METADATA_VERSION_STRING    = "SDL.app.metadata.version"
    #SDL_PROP_APP_METADATA_IDENTIFIER_STRING = "SDL.app.metadata.identifier"
    #SDL_PROP_APP_METADATA_CREATOR_STRING    = "SDL.app.metadata.creator"
    #SDL_PROP_APP_METADATA_COPYRIGHT_STRING  = "SDL.app.metadata.copyright"
    #SDL_PROP_APP_METADATA_URL_STRING        = "SDL.app.metadata.url"
    #SDL_PROP_APP_METADATA_TYPE_STRING       = "SDL.app.metadata.type"
    ;}

    ;{ Callback typedefs (declare your handler with ProcedureC so the calling convention matches)
    ; String params in callbacks come in as raw UTF-8 char* pointers; use PeekS(*p, -1, #PB_UTF8)
    ; inside the handler to read them as .s strings.
    PrototypeC SDL_MainThreadCallback(*UserData)
    PrototypeC SDL_HintCallback(*UserData, *Name, *OldValue, *NewValue)
    PrototypeC SDL_LogOutputFunction(*UserData, Category.l, Priority.l, *Message)
    PrototypeC SDL_EnumeratePropertiesCallback(*UserData, Props.l, *Name)
    PrototypeC SDL_CleanupPropertyCallback(*UserData, *Value)
    PrototypeC.l SDL_AssertionHandler(*Data, *UserData)
    PrototypeC.b SDL_EventFilter(*UserData, *Event)
    PrototypeC SDL_MouseMotionTransformCallback(*UserData, Timestamp.q, *Window, MouseID.l, *Xptr, *Yptr)
    ;}

    ;{ Rect struct (SDL_rect.h - SDL_Rect, used by Mouse + Keyboard text-input area)
    Structure SDL_Rect Align #PB_Structure_AlignC
        x.l
        y.l
        w.l
        h.l
    EndStructure
    ;}

    ;{ GUID (SDL_guid.h - SDL_GUID, 16 raw bytes identifying a device)
    Structure SDL_GUID Align #PB_Structure_AlignC
        data.a[16]    ; 16 unsigned bytes
    EndStructure
    ;}

    ;{ PowerState (SDL_power.h - SDL_PowerState enum, used by GetJoystickPowerInfo)
    #SDL_POWERSTATE_ERROR       = -1
    #SDL_POWERSTATE_UNKNOWN     = 0
    #SDL_POWERSTATE_ON_BATTERY  = 1
    #SDL_POWERSTATE_NO_BATTERY  = 2
    #SDL_POWERSTATE_CHARGING    = 3
    #SDL_POWERSTATE_CHARGED     = 4
    ;}

    ;{ Joystick types (SDL_joystick.h - SDL_JoystickType enum)
    #SDL_JOYSTICK_TYPE_UNKNOWN       = 0
    #SDL_JOYSTICK_TYPE_GAMEPAD       = 1
    #SDL_JOYSTICK_TYPE_WHEEL         = 2
    #SDL_JOYSTICK_TYPE_ARCADE_STICK  = 3
    #SDL_JOYSTICK_TYPE_FLIGHT_STICK  = 4
    #SDL_JOYSTICK_TYPE_DANCE_PAD     = 5
    #SDL_JOYSTICK_TYPE_GUITAR        = 6
    #SDL_JOYSTICK_TYPE_DRUM_KIT      = 7
    #SDL_JOYSTICK_TYPE_ARCADE_PAD    = 8
    #SDL_JOYSTICK_TYPE_THROTTLE      = 9
    #SDL_JOYSTICK_TYPE_COUNT         = 10
    ;}

    ;{ Joystick connection state (SDL_joystick.h)
    #SDL_JOYSTICK_CONNECTION_INVALID  = -1
    #SDL_JOYSTICK_CONNECTION_UNKNOWN  = 0
    #SDL_JOYSTICK_CONNECTION_WIRED    = 1
    #SDL_JOYSTICK_CONNECTION_WIRELESS = 2
    ;}

    ;{ Joystick axis bounds (SDL_joystick.h)
    #SDL_JOYSTICK_AXIS_MAX =  32767
    #SDL_JOYSTICK_AXIS_MIN = -32768
    ;}

    ;{ Joystick hat positions (SDL_joystick.h - Uint8 bitfield)
    #SDL_HAT_CENTERED  = $00
    #SDL_HAT_UP        = $01
    #SDL_HAT_RIGHT     = $02
    #SDL_HAT_DOWN      = $04
    #SDL_HAT_LEFT      = $08
    #SDL_HAT_RIGHTUP   = #SDL_HAT_RIGHT | #SDL_HAT_UP        ; $03
    #SDL_HAT_RIGHTDOWN = #SDL_HAT_RIGHT | #SDL_HAT_DOWN      ; $06
    #SDL_HAT_LEFTUP    = #SDL_HAT_LEFT  | #SDL_HAT_UP        ; $09
    #SDL_HAT_LEFTDOWN  = #SDL_HAT_LEFT  | #SDL_HAT_DOWN      ; $0C
    ;}

    ;{ Joystick property keys (SDL_joystick.h - read with GetBooleanProperty)
    #SDL_PROP_JOYSTICK_CAP_MONO_LED_BOOLEAN       = "SDL.joystick.cap.mono_led"
    #SDL_PROP_JOYSTICK_CAP_RGB_LED_BOOLEAN        = "SDL.joystick.cap.rgb_led"
    #SDL_PROP_JOYSTICK_CAP_PLAYER_LED_BOOLEAN     = "SDL.joystick.cap.player_led"
    #SDL_PROP_JOYSTICK_CAP_RUMBLE_BOOLEAN         = "SDL.joystick.cap.rumble"
    #SDL_PROP_JOYSTICK_CAP_TRIGGER_RUMBLE_BOOLEAN = "SDL.joystick.cap.trigger_rumble"
    ;}

    ;{ Touch finger (SDL_touch.h - SDL_Finger struct)
    Structure SDL_Finger Align #PB_Structure_AlignC
        id.q          ; SDL_FingerID (Uint64)
        x.f           ; normalized 0..1
        y.f           ; normalized 0..1
        pressure.f    ; normalized 0..1
    EndStructure
    ;}

    ;{ Touch device type (SDL_touch.h - SDL_TouchDeviceType enum)
    #SDL_TOUCH_DEVICE_INVALID            = -1
    #SDL_TOUCH_DEVICE_DIRECT             = 0   ; touch screen with window-relative coords
    #SDL_TOUCH_DEVICE_INDIRECT_ABSOLUTE  = 1   ; trackpad with absolute device coords
    #SDL_TOUCH_DEVICE_INDIRECT_RELATIVE  = 2   ; trackpad with cursor-relative coords

    ; Special TouchID values (these are Uint64; PB constants are 64-bit ints natively)
    #SDL_MOUSE_TOUCHID = -1   ; ((SDL_TouchID)-1) - touch events from mouse synthesis
    #SDL_PEN_TOUCHID   = -2   ; ((SDL_TouchID)-2) - touch events from pen synthesis
    ;}

    ;{ Pen axis (SDL_pen.h - SDL_PenAxis enum)
    #SDL_PEN_AXIS_PRESSURE            = 0   ; 0..1
    #SDL_PEN_AXIS_XTILT               = 1   ; -90..90
    #SDL_PEN_AXIS_YTILT               = 2   ; -90..90
    #SDL_PEN_AXIS_DISTANCE            = 3   ; 0..1
    #SDL_PEN_AXIS_ROTATION            = 4   ; -180..179.9
    #SDL_PEN_AXIS_SLIDER              = 5   ; 0..1 (e.g. airbrush wheel)
    #SDL_PEN_AXIS_TANGENTIAL_PRESSURE = 6   ; barrel-squeeze pressure
    #SDL_PEN_AXIS_COUNT               = 7
    ;}

    ;{ Pen device type (SDL_pen.h - SDL_PenDeviceType enum)
    #SDL_PEN_DEVICE_TYPE_INVALID  = -1
    #SDL_PEN_DEVICE_TYPE_UNKNOWN  = 0
    #SDL_PEN_DEVICE_TYPE_DIRECT   = 1
    #SDL_PEN_DEVICE_TYPE_INDIRECT = 2
    ;}

    ;{ Pen input flags (SDL_pen.h - SDL_PenInputFlags, Uint32 bitfield)
    #SDL_PEN_INPUT_DOWN       = $00000001   ; 1 << 0
    #SDL_PEN_INPUT_BUTTON_1   = $00000002   ; 1 << 1
    #SDL_PEN_INPUT_BUTTON_2   = $00000004   ; 1 << 2
    #SDL_PEN_INPUT_BUTTON_3   = $00000008   ; 1 << 3
    #SDL_PEN_INPUT_BUTTON_4   = $00000010   ; 1 << 4
    #SDL_PEN_INPUT_BUTTON_5   = $00000020   ; 1 << 5
    #SDL_PEN_INPUT_ERASER_TIP = $40000000   ; 1 << 30
    ;}

    ;{ Sensor type (SDL_sensor.h - SDL_SensorType enum)
    #SDL_SENSOR_INVALID = -1
    #SDL_SENSOR_UNKNOWN = 0
    #SDL_SENSOR_ACCEL   = 1   ; accelerometer (m/s^2)
    #SDL_SENSOR_GYRO    = 2   ; gyroscope (rad/s)
    #SDL_SENSOR_ACCEL_L = 3   ; left Joy-Con / Wii nunchuk accelerometer
    #SDL_SENSOR_GYRO_L  = 4
    #SDL_SENSOR_ACCEL_R = 5
    #SDL_SENSOR_GYRO_R  = 6
    #SDL_SENSOR_COUNT   = 7

    ; Standard gravity acceleration constant - SI m/s^2, used to interpret accelerometer readings
    Macro SDL_STANDARD_GRAVITY
        9.80665
    EndMacro
    ;}

    ;{ Gamepad type (SDL_gamepad.h - SDL_GamepadType enum)
    #SDL_GAMEPAD_TYPE_UNKNOWN                       = 0
    #SDL_GAMEPAD_TYPE_STANDARD                      = 1
    #SDL_GAMEPAD_TYPE_XBOX360                       = 2
    #SDL_GAMEPAD_TYPE_XBOXONE                       = 3
    #SDL_GAMEPAD_TYPE_PS3                           = 4
    #SDL_GAMEPAD_TYPE_PS4                           = 5
    #SDL_GAMEPAD_TYPE_PS5                           = 6
    #SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_PRO           = 7
    #SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_LEFT   = 8
    #SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT  = 9
    #SDL_GAMEPAD_TYPE_NINTENDO_SWITCH_JOYCON_PAIR   = 10
    #SDL_GAMEPAD_TYPE_GAMECUBE                      = 11
    #SDL_GAMEPAD_TYPE_STEAM                         = 12
    #SDL_GAMEPAD_TYPE_COUNT                         = 13
    ;}

    ;{ Gamepad axis (SDL_gamepad.h - SDL_GamepadAxis enum)
    #SDL_GAMEPAD_AXIS_INVALID       = -1
    #SDL_GAMEPAD_AXIS_LEFTX         = 0
    #SDL_GAMEPAD_AXIS_LEFTY         = 1
    #SDL_GAMEPAD_AXIS_RIGHTX        = 2
    #SDL_GAMEPAD_AXIS_RIGHTY        = 3
    #SDL_GAMEPAD_AXIS_LEFT_TRIGGER  = 4
    #SDL_GAMEPAD_AXIS_RIGHT_TRIGGER = 5
    #SDL_GAMEPAD_AXIS_COUNT         = 6
    ;}

    ;{ Gamepad buttons (SDL_gamepad.h - SDL_GamepadButton enum)
    #SDL_GAMEPAD_BUTTON_INVALID         = -1
    #SDL_GAMEPAD_BUTTON_SOUTH           = 0   ; Xbox A
    #SDL_GAMEPAD_BUTTON_EAST            = 1   ; Xbox B
    #SDL_GAMEPAD_BUTTON_WEST            = 2   ; Xbox X
    #SDL_GAMEPAD_BUTTON_NORTH           = 3   ; Xbox Y
    #SDL_GAMEPAD_BUTTON_BACK            = 4
    #SDL_GAMEPAD_BUTTON_GUIDE           = 5
    #SDL_GAMEPAD_BUTTON_START           = 6
    #SDL_GAMEPAD_BUTTON_LEFT_STICK      = 7
    #SDL_GAMEPAD_BUTTON_RIGHT_STICK     = 8
    #SDL_GAMEPAD_BUTTON_LEFT_SHOULDER   = 9
    #SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER  = 10
    #SDL_GAMEPAD_BUTTON_DPAD_UP         = 11
    #SDL_GAMEPAD_BUTTON_DPAD_DOWN       = 12
    #SDL_GAMEPAD_BUTTON_DPAD_LEFT       = 13
    #SDL_GAMEPAD_BUTTON_DPAD_RIGHT      = 14
    #SDL_GAMEPAD_BUTTON_MISC1           = 15
    #SDL_GAMEPAD_BUTTON_RIGHT_PADDLE1   = 16
    #SDL_GAMEPAD_BUTTON_LEFT_PADDLE1    = 17
    #SDL_GAMEPAD_BUTTON_RIGHT_PADDLE2   = 18
    #SDL_GAMEPAD_BUTTON_LEFT_PADDLE2    = 19
    #SDL_GAMEPAD_BUTTON_TOUCHPAD        = 20
    #SDL_GAMEPAD_BUTTON_MISC2           = 21
    #SDL_GAMEPAD_BUTTON_MISC3           = 22
    #SDL_GAMEPAD_BUTTON_MISC4           = 23
    #SDL_GAMEPAD_BUTTON_MISC5           = 24
    #SDL_GAMEPAD_BUTTON_MISC6           = 25
    #SDL_GAMEPAD_BUTTON_COUNT           = 26
    ;}

    ;{ Gamepad button label (SDL_gamepad.h - SDL_GamepadButtonLabel enum)
    #SDL_GAMEPAD_BUTTON_LABEL_UNKNOWN  = 0
    #SDL_GAMEPAD_BUTTON_LABEL_A        = 1
    #SDL_GAMEPAD_BUTTON_LABEL_B        = 2
    #SDL_GAMEPAD_BUTTON_LABEL_X        = 3
    #SDL_GAMEPAD_BUTTON_LABEL_Y        = 4
    #SDL_GAMEPAD_BUTTON_LABEL_CROSS    = 5
    #SDL_GAMEPAD_BUTTON_LABEL_CIRCLE   = 6
    #SDL_GAMEPAD_BUTTON_LABEL_SQUARE   = 7
    #SDL_GAMEPAD_BUTTON_LABEL_TRIANGLE = 8
    ;}

    ;{ Gamepad binding type + capsense (SDL_gamepad.h)
    #SDL_GAMEPAD_BINDTYPE_NONE   = 0
    #SDL_GAMEPAD_BINDTYPE_BUTTON = 1
    #SDL_GAMEPAD_BINDTYPE_AXIS   = 2
    #SDL_GAMEPAD_BINDTYPE_HAT    = 3

    #SDL_GAMEPAD_CAPSENSE_INVALID     = -1
    #SDL_GAMEPAD_CAPSENSE_LEFT_STICK  = 0
    #SDL_GAMEPAD_CAPSENSE_RIGHT_STICK = 1
    #SDL_GAMEPAD_CAPSENSE_LEFT_GRIP   = 2
    #SDL_GAMEPAD_CAPSENSE_RIGHT_GRIP  = 3
    #SDL_GAMEPAD_CAPSENSE_COUNT       = 4
    ;}

    ;{ Gamepad binding (SDL_gamepad.h - SDL_GamepadBinding struct, 32 bytes)
    ; The 12-byte input + output payloads are nested C unions. Interpret per *_type:
    ;   BUTTON: input/output[0] = button index
    ;   AXIS:   input/output[0] = axis index, [1] = axis_min, [2] = axis_max
    ;   HAT:    input[0] = hat index, input[1] = hat_mask (input-only)
    Structure SDL_GamepadBinding Align #PB_Structure_AlignC
        input_type.l
        input.l[3]
        output_type.l
        output.l[3]
    EndStructure
    ;}

    ;{ Virtual joystick descriptors (SDL_joystick.h - for AttachVirtualJoystick)
    Structure SDL_VirtualJoystickSensorDesc Align #PB_Structure_AlignC
        type.l        ; SDL_SensorType
        rate.f        ; update frequency Hz, 0.0 = unspecified
    EndStructure

    Structure SDL_VirtualJoystickTouchpadDesc Align #PB_Structure_AlignC
        nfingers.w
        padding.w[3]
    EndStructure

    ; Virtual desc with embedded function-pointer fields. Set callback fields with @YourProcC()
    ; or leave 0 to skip. The struct is large; SizeOf at runtime to confirm against your SDL.
    Structure SDL_VirtualJoystickDesc Align #PB_Structure_AlignC
        version.l         ; Uint32
        type.w            ; Uint16 - SDL_JoystickType cast
        padding.w
        vendor_id.w
        product_id.w
        naxes.w
        nbuttons.w
        nballs.w
        nhats.w
        ntouchpads.w
        nsensors.w
        padding2.w[2]
        button_mask.l     ; Uint32
        axis_mask.l       ; Uint32
        *name             ; const char *
        *touchpads        ; const SDL_VirtualJoystickTouchpadDesc *
        *sensors          ; const SDL_VirtualJoystickSensorDesc *
        *userdata         ; void *
        *Update           ; void (*)(void *userdata)
        *SetPlayerIndex   ; void (*)(void *userdata, int player_index)
        *Rumble           ; bool (*)(void *userdata, Uint16 low_freq, Uint16 high_freq)
        *RumbleTriggers   ; bool (*)(void *userdata, Uint16 left, Uint16 right)
        *SetLED           ; bool (*)(void *userdata, Uint8 r, Uint8 g, Uint8 b)
        *SendEffect       ; bool (*)(void *userdata, const void *data, int size)
        *SetSensorsEnabled ; bool (*)(void *userdata, bool enabled)
        *Cleanup          ; void (*)(void *userdata)
    EndStructure
    ;}

    ;{ Cursor frame info (SDL_mouse.h - SDL_CursorFrameInfo, used by CreateAnimatedCursor)
    Structure SDL_CursorFrameInfo Align #PB_Structure_AlignC
        *surface       ; SDL_Surface * (opaque until Video is wrapped)
        duration.l     ; Uint32 - milliseconds, 0 = infinite
    EndStructure
    ;}

    ;{ Capitalization (SDL_keyboard.h - SDL_Capitalization enum, for text-input properties)
    #SDL_CAPITALIZE_NONE      = 0
    #SDL_CAPITALIZE_SENTENCES = 1
    #SDL_CAPITALIZE_WORDS     = 2
    #SDL_CAPITALIZE_LETTERS   = 3
    ;}

    ;{ TextInputType (SDL_keyboard.h - SDL_TextInputType enum, for text-input properties)
    #SDL_TEXTINPUT_TYPE_TEXT                   = 0
    #SDL_TEXTINPUT_TYPE_TEXT_NAME              = 1
    #SDL_TEXTINPUT_TYPE_TEXT_EMAIL             = 2
    #SDL_TEXTINPUT_TYPE_TEXT_USERNAME          = 3
    #SDL_TEXTINPUT_TYPE_TEXT_PASSWORD_HIDDEN   = 4
    #SDL_TEXTINPUT_TYPE_TEXT_PASSWORD_VISIBLE  = 5
    #SDL_TEXTINPUT_TYPE_NUMBER                 = 6
    #SDL_TEXTINPUT_TYPE_NUMBER_PASSWORD_HIDDEN = 7
    #SDL_TEXTINPUT_TYPE_NUMBER_PASSWORD_VISIBLE = 8
    ;}

    ;{ Text-input property keys (SDL_keyboard.h - for StartTextInputWithProperties)
    #SDL_PROP_TEXTINPUT_TYPE_NUMBER             = "SDL.textinput.type"
    #SDL_PROP_TEXTINPUT_CAPITALIZATION_NUMBER   = "SDL.textinput.capitalization"
    #SDL_PROP_TEXTINPUT_AUTOCORRECT_BOOLEAN     = "SDL.textinput.autocorrect"
    #SDL_PROP_TEXTINPUT_MULTILINE_BOOLEAN       = "SDL.textinput.multiline"
    #SDL_PROP_TEXTINPUT_MAX_LENGTH_NUMBER       = "SDL.textinput.max_length"
    #SDL_PROP_TEXTINPUT_TITLE_STRING            = "SDL.textinput.title"
    #SDL_PROP_TEXTINPUT_PLACEHOLDER_STRING      = "SDL.textinput.placeholder"
    #SDL_PROP_TEXTINPUT_DEFAULT_TEXT_STRING     = "SDL.textinput.default_text"
    #SDL_PROP_TEXTINPUT_ANDROID_INPUTTYPE_NUMBER = "SDL.textinput.android.inputtype"
    ;}

    ;{ Mouse buttons + masks (SDL_mouse.h)
    #SDL_BUTTON_LEFT   = 1
    #SDL_BUTTON_MIDDLE = 2
    #SDL_BUTTON_RIGHT  = 3
    #SDL_BUTTON_X1     = 4
    #SDL_BUTTON_X2     = 5

    ; SDL_BUTTON_MASK(X) = (1u << ((X) - 1))
    #SDL_BUTTON_LMASK  = 1   ; 1 << 0
    #SDL_BUTTON_MMASK  = 2   ; 1 << 1
    #SDL_BUTTON_RMASK  = 4   ; 1 << 2
    #SDL_BUTTON_X1MASK = 8   ; 1 << 3
    #SDL_BUTTON_X2MASK = 16  ; 1 << 4

    ; Special mouse instance IDs (NOT real device IDs - these mark synthetic events)
    #SDL_TOUCH_MOUSEID = $FFFFFFFF   ; ((SDL_MouseID)-1) - touch-generated mouse events
    #SDL_PEN_MOUSEID   = $FFFFFFFE   ; ((SDL_MouseID)-2) - pen-generated mouse events
    ;}

    ;{ Mouse wheel direction (SDL_mouse.h - SDL_MouseWheelDirection enum)
    #SDL_MOUSEWHEEL_NORMAL  = 0
    #SDL_MOUSEWHEEL_FLIPPED = 1
    ;}

    ;{ System cursors (SDL_mouse.h - SDL_SystemCursor enum)
    #SDL_SYSTEM_CURSOR_DEFAULT       = 0
    #SDL_SYSTEM_CURSOR_TEXT          = 1
    #SDL_SYSTEM_CURSOR_WAIT          = 2
    #SDL_SYSTEM_CURSOR_CROSSHAIR     = 3
    #SDL_SYSTEM_CURSOR_PROGRESS      = 4
    #SDL_SYSTEM_CURSOR_NWSE_RESIZE   = 5
    #SDL_SYSTEM_CURSOR_NESW_RESIZE   = 6
    #SDL_SYSTEM_CURSOR_EW_RESIZE     = 7
    #SDL_SYSTEM_CURSOR_NS_RESIZE     = 8
    #SDL_SYSTEM_CURSOR_MOVE          = 9
    #SDL_SYSTEM_CURSOR_NOT_ALLOWED   = 10
    #SDL_SYSTEM_CURSOR_POINTER       = 11
    #SDL_SYSTEM_CURSOR_NW_RESIZE     = 12
    #SDL_SYSTEM_CURSOR_N_RESIZE      = 13
    #SDL_SYSTEM_CURSOR_NE_RESIZE     = 14
    #SDL_SYSTEM_CURSOR_E_RESIZE      = 15
    #SDL_SYSTEM_CURSOR_SE_RESIZE     = 16
    #SDL_SYSTEM_CURSOR_S_RESIZE      = 17
    #SDL_SYSTEM_CURSOR_SW_RESIZE     = 18
    #SDL_SYSTEM_CURSOR_W_RESIZE      = 19
    #SDL_SYSTEM_CURSOR_CONTEXT_MENU  = 20
    #SDL_SYSTEM_CURSOR_HELP          = 21
    #SDL_SYSTEM_CURSOR_CELL          = 22
    #SDL_SYSTEM_CURSOR_VERTICAL_TEXT = 23
    #SDL_SYSTEM_CURSOR_ALIAS         = 24
    #SDL_SYSTEM_CURSOR_COPY          = 25
    #SDL_SYSTEM_CURSOR_NO_DROP       = 26
    #SDL_SYSTEM_CURSOR_GRAB          = 27
    #SDL_SYSTEM_CURSOR_GRABBING      = 28
    #SDL_SYSTEM_CURSOR_COL_RESIZE    = 29
    #SDL_SYSTEM_CURSOR_ROW_RESIZE    = 30
    #SDL_SYSTEM_CURSOR_ALL_SCROLL    = 31
    #SDL_SYSTEM_CURSOR_ZOOM_IN       = 32
    #SDL_SYSTEM_CURSOR_ZOOM_OUT      = 33
    #SDL_SYSTEM_CURSOR_COUNT         = 34
    ;}

    ;{ Event action (SDL_events.h - SDL_EventAction enum, for SDL_PeepEvents)
    #SDL_ADDEVENT  = 0   ; add events to the back of the queue
    #SDL_PEEKEVENT = 1   ; check but don't remove events
    #SDL_GETEVENT  = 2   ; retrieve and remove events from the front
    ;}

    ;{ Event types (SDL_events.h - SDL_EventType enum, Uint32)
    #SDL_EVENT_FIRST = 0

    ; Application events
    #SDL_EVENT_QUIT                       = $100
    #SDL_EVENT_TERMINATING                = $101
    #SDL_EVENT_LOW_MEMORY                 = $102
    #SDL_EVENT_WILL_ENTER_BACKGROUND      = $103
    #SDL_EVENT_DID_ENTER_BACKGROUND       = $104
    #SDL_EVENT_WILL_ENTER_FOREGROUND      = $105
    #SDL_EVENT_DID_ENTER_FOREGROUND       = $106
    #SDL_EVENT_LOCALE_CHANGED             = $107
    #SDL_EVENT_SYSTEM_THEME_CHANGED       = $108

    ; Display events
    #SDL_EVENT_DISPLAY_ORIENTATION                = $151
    #SDL_EVENT_DISPLAY_ADDED                      = $152
    #SDL_EVENT_DISPLAY_REMOVED                    = $153
    #SDL_EVENT_DISPLAY_MOVED                      = $154
    #SDL_EVENT_DISPLAY_DESKTOP_MODE_CHANGED       = $155
    #SDL_EVENT_DISPLAY_CURRENT_MODE_CHANGED       = $156
    #SDL_EVENT_DISPLAY_CONTENT_SCALE_CHANGED      = $157
    #SDL_EVENT_DISPLAY_USABLE_BOUNDS_CHANGED      = $158
    #SDL_EVENT_DISPLAY_FIRST = #SDL_EVENT_DISPLAY_ORIENTATION
    #SDL_EVENT_DISPLAY_LAST  = #SDL_EVENT_DISPLAY_USABLE_BOUNDS_CHANGED

    ; Window events (0x200-0x201 reserved for sdl2-compat)
    #SDL_EVENT_WINDOW_SHOWN                  = $202
    #SDL_EVENT_WINDOW_HIDDEN                 = $203
    #SDL_EVENT_WINDOW_EXPOSED                = $204
    #SDL_EVENT_WINDOW_MOVED                  = $205
    #SDL_EVENT_WINDOW_RESIZED                = $206
    #SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED     = $207
    #SDL_EVENT_WINDOW_METAL_VIEW_RESIZED     = $208
    #SDL_EVENT_WINDOW_MINIMIZED              = $209
    #SDL_EVENT_WINDOW_MAXIMIZED              = $20A
    #SDL_EVENT_WINDOW_RESTORED               = $20B
    #SDL_EVENT_WINDOW_MOUSE_ENTER            = $20C
    #SDL_EVENT_WINDOW_MOUSE_LEAVE            = $20D
    #SDL_EVENT_WINDOW_FOCUS_GAINED           = $20E
    #SDL_EVENT_WINDOW_FOCUS_LOST             = $20F
    #SDL_EVENT_WINDOW_CLOSE_REQUESTED        = $210
    #SDL_EVENT_WINDOW_HIT_TEST               = $211
    #SDL_EVENT_WINDOW_ICCPROF_CHANGED        = $212
    #SDL_EVENT_WINDOW_DISPLAY_CHANGED        = $213
    #SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED  = $214
    #SDL_EVENT_WINDOW_SAFE_AREA_CHANGED      = $215
    #SDL_EVENT_WINDOW_OCCLUDED               = $216
    #SDL_EVENT_WINDOW_ENTER_FULLSCREEN       = $217
    #SDL_EVENT_WINDOW_LEAVE_FULLSCREEN       = $218
    #SDL_EVENT_WINDOW_DESTROYED              = $219
    #SDL_EVENT_WINDOW_HDR_STATE_CHANGED      = $21A
    #SDL_EVENT_WINDOW_SETTINGS_CHANGED       = $21B
    #SDL_EVENT_WINDOW_FIRST = #SDL_EVENT_WINDOW_SHOWN
    #SDL_EVENT_WINDOW_LAST  = #SDL_EVENT_WINDOW_SETTINGS_CHANGED

    ; Keyboard events
    #SDL_EVENT_KEY_DOWN                    = $300
    #SDL_EVENT_KEY_UP                      = $301
    #SDL_EVENT_TEXT_EDITING                = $302
    #SDL_EVENT_TEXT_INPUT                  = $303
    #SDL_EVENT_KEYMAP_CHANGED              = $304
    #SDL_EVENT_KEYBOARD_ADDED              = $305
    #SDL_EVENT_KEYBOARD_REMOVED            = $306
    #SDL_EVENT_TEXT_EDITING_CANDIDATES     = $307
    #SDL_EVENT_SCREEN_KEYBOARD_SHOWN       = $308
    #SDL_EVENT_SCREEN_KEYBOARD_HIDDEN      = $309

    ; Mouse events
    #SDL_EVENT_MOUSE_MOTION                = $400
    #SDL_EVENT_MOUSE_BUTTON_DOWN           = $401
    #SDL_EVENT_MOUSE_BUTTON_UP             = $402
    #SDL_EVENT_MOUSE_WHEEL                 = $403
    #SDL_EVENT_MOUSE_ADDED                 = $404
    #SDL_EVENT_MOUSE_REMOVED               = $405

    ; Joystick events
    #SDL_EVENT_JOYSTICK_AXIS_MOTION        = $600
    #SDL_EVENT_JOYSTICK_BALL_MOTION        = $601
    #SDL_EVENT_JOYSTICK_HAT_MOTION         = $602
    #SDL_EVENT_JOYSTICK_BUTTON_DOWN        = $603
    #SDL_EVENT_JOYSTICK_BUTTON_UP          = $604
    #SDL_EVENT_JOYSTICK_ADDED              = $605
    #SDL_EVENT_JOYSTICK_REMOVED            = $606
    #SDL_EVENT_JOYSTICK_BATTERY_UPDATED    = $607
    #SDL_EVENT_JOYSTICK_UPDATE_COMPLETE    = $608

    ; Gamepad events
    #SDL_EVENT_GAMEPAD_AXIS_MOTION         = $650
    #SDL_EVENT_GAMEPAD_BUTTON_DOWN         = $651
    #SDL_EVENT_GAMEPAD_BUTTON_UP           = $652
    #SDL_EVENT_GAMEPAD_ADDED               = $653
    #SDL_EVENT_GAMEPAD_REMOVED             = $654
    #SDL_EVENT_GAMEPAD_REMAPPED            = $655
    #SDL_EVENT_GAMEPAD_TOUCHPAD_DOWN       = $656
    #SDL_EVENT_GAMEPAD_TOUCHPAD_MOTION     = $657
    #SDL_EVENT_GAMEPAD_TOUCHPAD_UP         = $658
    #SDL_EVENT_GAMEPAD_SENSOR_UPDATE       = $659
    #SDL_EVENT_GAMEPAD_UPDATE_COMPLETE     = $65A
    #SDL_EVENT_GAMEPAD_STEAM_HANDLE_UPDATED= $65B
    #SDL_EVENT_GAMEPAD_CAPSENSE_TOUCH      = $65C
    #SDL_EVENT_GAMEPAD_CAPSENSE_RELEASE    = $65D

    ; Touch events
    #SDL_EVENT_FINGER_DOWN                 = $700
    #SDL_EVENT_FINGER_UP                   = $701
    #SDL_EVENT_FINGER_MOTION               = $702
    #SDL_EVENT_FINGER_CANCELED             = $703

    ; Pinch gesture events
    #SDL_EVENT_PINCH_BEGIN                 = $710
    #SDL_EVENT_PINCH_UPDATE                = $711
    #SDL_EVENT_PINCH_END                   = $712

    ; Clipboard events
    #SDL_EVENT_CLIPBOARD_UPDATE            = $900

    ; Drag and drop events
    #SDL_EVENT_DROP_FILE                   = $1000
    #SDL_EVENT_DROP_TEXT                   = $1001
    #SDL_EVENT_DROP_BEGIN                  = $1002
    #SDL_EVENT_DROP_COMPLETE               = $1003
    #SDL_EVENT_DROP_POSITION               = $1004

    ; Audio hotplug
    #SDL_EVENT_AUDIO_DEVICE_ADDED          = $1100
    #SDL_EVENT_AUDIO_DEVICE_REMOVED        = $1101
    #SDL_EVENT_AUDIO_DEVICE_FORMAT_CHANGED = $1102

    ; Sensor
    #SDL_EVENT_SENSOR_UPDATE               = $1200

    ; Pen events
    #SDL_EVENT_PEN_PROXIMITY_IN            = $1300
    #SDL_EVENT_PEN_PROXIMITY_OUT           = $1301
    #SDL_EVENT_PEN_DOWN                    = $1302
    #SDL_EVENT_PEN_UP                      = $1303
    #SDL_EVENT_PEN_BUTTON_DOWN             = $1304
    #SDL_EVENT_PEN_BUTTON_UP               = $1305
    #SDL_EVENT_PEN_MOTION                  = $1306
    #SDL_EVENT_PEN_AXIS                    = $1307

    ; Camera hotplug
    #SDL_EVENT_CAMERA_DEVICE_ADDED         = $1400
    #SDL_EVENT_CAMERA_DEVICE_REMOVED       = $1401
    #SDL_EVENT_CAMERA_DEVICE_APPROVED      = $1402
    #SDL_EVENT_CAMERA_DEVICE_DENIED        = $1403

    ; Render events
    #SDL_EVENT_RENDER_TARGETS_RESET        = $2000
    #SDL_EVENT_RENDER_DEVICE_RESET         = $2001
    #SDL_EVENT_RENDER_DEVICE_LOST          = $2002

    ; Reserved for private platforms
    #SDL_EVENT_PRIVATE0                    = $4000
    #SDL_EVENT_PRIVATE1                    = $4001
    #SDL_EVENT_PRIVATE2                    = $4002
    #SDL_EVENT_PRIVATE3                    = $4003

    ; Internal
    #SDL_EVENT_POLL_SENTINEL               = $7F00

    ; User events: allocate via RegisterEvents(); range is USER..LAST
    #SDL_EVENT_USER                        = $8000
    #SDL_EVENT_LAST                        = $FFFF
    ;}

    ;{ Event structures (SDL_events.h)
    ; All event structs start with a 16-byte common header (type, reserved, timestamp).
    ; The full SDL_Event union is exactly 128 bytes.

    Structure SDL_CommonEvent Align #PB_Structure_AlignC
        type.l       ; Uint32  - SDL_EventType
        reserved.l   ; Uint32
        timestamp.q  ; Uint64  - nanoseconds from SDL_GetTicksNS()
    EndStructure

    Structure SDL_DisplayEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        displayID.l   ; SDL_DisplayID (Uint32)
        data1.l       ; Sint32 - event dependent
        data2.l       ; Sint32 - event dependent
    EndStructure

    Structure SDL_WindowEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l    ; SDL_WindowID (Uint32)
        data1.l       ; Sint32 - event dependent
        data2.l       ; Sint32 - event dependent
    EndStructure

    Structure SDL_KeyboardDeviceEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l       ; SDL_KeyboardID (Uint32)
    EndStructure

    Structure SDL_KeyboardEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l    ; SDL_WindowID
        which.l       ; SDL_KeyboardID - 0 if unknown/virtual
        scancode.l    ; SDL_Scancode (enum, Uint32-sized)
        key.l         ; SDL_Keycode (Uint32)
        keymod.w      ; SDL_Keymod (Uint16) - renamed from `mod` (PB reserves Mod)
        raw.w         ; Uint16 - platform-dependent scancode
        down.b        ; bool
        repeat.b      ; bool
    EndStructure

    Structure SDL_TextEditingEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        *text         ; const char *  UTF-8 editing text
        start.l       ; Sint32 - start cursor of selection, or -1
        length.l      ; Sint32 - length of selection, or -1
    EndStructure

    Structure SDL_TextEditingCandidatesEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        *candidates           ; const char * const *  array of candidate cstrs
        num_candidates.l      ; Sint32
        selected_candidate.l  ; Sint32 - or -1 if none
        horizontal.b          ; bool
        padding1.b
        padding2.b
        padding3.b
    EndStructure

    Structure SDL_TextInputEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        *text         ; const char *  UTF-8 input text
    EndStructure

    Structure SDL_MouseDeviceEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l       ; SDL_MouseID
    EndStructure

    Structure SDL_MouseMotionEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l       ; SDL_MouseID (or SDL_TOUCH_MOUSEID / SDL_PEN_MOUSEID)
        state.l       ; SDL_MouseButtonFlags (Uint32) - current button state
        x.f           ; X relative to window
        y.f           ; Y relative to window
        xrel.f        ; relative motion X
        yrel.f        ; relative motion Y
    EndStructure

    Structure SDL_MouseButtonEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l       ; SDL_MouseID
        button.b      ; Uint8 - button index
        down.b        ; bool
        clicks.b      ; Uint8 - 1 single, 2 double, etc.
        padding.b
        x.f
        y.f
    EndStructure

    Structure SDL_MouseWheelEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l
        x.f                  ; horizontal scroll amount
        y.f                  ; vertical scroll amount
        direction.l          ; SDL_MouseWheelDirection enum
        mouse_x.f
        mouse_y.f
        integer_x.l          ; Sint32 - whole-tick horizontal
        integer_y.l          ; Sint32 - whole-tick vertical
    EndStructure

    Structure SDL_JoyDeviceEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l               ; SDL_JoystickID
    EndStructure

    Structure SDL_JoyAxisEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        axis.b                ; Uint8 - axis index
        padding1.b
        padding2.b
        padding3.b
        value.w               ; Sint16 - -32768..32767
        padding4.w            ; Uint16
    EndStructure

    Structure SDL_JoyBallEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        ball.b                ; Uint8
        padding1.b
        padding2.b
        padding3.b
        xrel.w                ; Sint16
        yrel.w                ; Sint16
    EndStructure

    Structure SDL_JoyHatEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        hat.b                 ; Uint8
        value.b               ; Uint8 - hat position (SDL_HAT_* constants)
        padding1.b
        padding2.b
    EndStructure

    Structure SDL_JoyButtonEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        button.b              ; Uint8
        down.b                ; bool
        padding1.b
        padding2.b
    EndStructure

    Structure SDL_JoyBatteryEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        state.l               ; SDL_PowerState (enum)
        percent.l             ; int - battery percent
    EndStructure

    Structure SDL_GamepadDeviceEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l               ; SDL_JoystickID
    EndStructure

    Structure SDL_GamepadAxisEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        axis.b                ; Uint8 - SDL_GamepadAxis
        padding1.b
        padding2.b
        padding3.b
        value.w               ; Sint16
        padding4.w            ; Uint16
    EndStructure

    Structure SDL_GamepadButtonEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        button.b              ; Uint8 - SDL_GamepadButton
        down.b                ; bool
        padding1.b
        padding2.b
    EndStructure

    Structure SDL_GamepadTouchpadEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        touchpad.l            ; Sint32
        finger.l              ; Sint32
        x.f                   ; normalized 0..1
        y.f
        pressure.f            ; normalized 0..1
    EndStructure

    Structure SDL_GamepadSensorEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        sensor.l                ; Sint32 - SDL_SensorType value
        data.f[3]               ; sensor data, up to 3 values
        sensor_timestamp.q      ; Uint64 - sensor's own timestamp
    EndStructure

    Structure SDL_GamepadCapSenseEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l
        capsense.b              ; Uint8 - SDL_GamepadCapSenseType
        down.b                  ; bool
        padding1.b
        padding2.b
    EndStructure

    Structure SDL_AudioDeviceEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l                 ; SDL_AudioDeviceID
        recording.b             ; bool - true if recording device, false if playback
        padding1.b
        padding2.b
        padding3.b
    EndStructure

    Structure SDL_CameraDeviceEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l                 ; SDL_CameraID
    EndStructure

    Structure SDL_SensorEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        which.l                 ; SDL_SensorID
        data.f[6]               ; up to 6 sensor values
        sensor_timestamp.q
    EndStructure

    Structure SDL_QuitEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
    EndStructure

    Structure SDL_UserEvent Align #PB_Structure_AlignC
        type.l                  ; user event type from RegisterEvents()
        reserved.l
        timestamp.q
        windowID.l              ; 0 if none
        code.l                  ; Sint32 - user code
        *data1
        *data2
    EndStructure

    Structure SDL_TouchFingerEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        touchID.q               ; SDL_TouchID (Uint64)
        fingerID.q              ; SDL_FingerID (Uint64)
        x.f                     ; normalized 0..1
        y.f
        dx.f                    ; normalized -1..1
        dy.f
        pressure.f              ; normalized 0..1
        windowID.l
    EndStructure

    Structure SDL_PinchFingerEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        scale.f                 ; <1 zoom out, >1 zoom in
        windowID.l
    EndStructure

    Structure SDL_PenProximityEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l                 ; SDL_PenID
    EndStructure

    Structure SDL_PenTouchEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l                 ; SDL_PenID
        pen_state.l             ; SDL_PenInputFlags (Uint32)
        x.f
        y.f
        eraser.b                ; bool
        down.b                  ; bool
    EndStructure

    Structure SDL_PenMotionEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l
        pen_state.l
        x.f
        y.f
    EndStructure

    Structure SDL_PenButtonEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l
        pen_state.l
        x.f
        y.f
        button.b                ; Uint8 - first button is 1
        down.b                  ; bool
    EndStructure

    Structure SDL_PenAxisEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        which.l
        pen_state.l
        x.f
        y.f
        axis.l                  ; SDL_PenAxis enum
        value.f
    EndStructure

    Structure SDL_RenderEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l              ; window containing the renderer
    EndStructure

    Structure SDL_DropEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        windowID.l
        x.f
        y.f
        *source                 ; const char * source app, or NULL
        *data                   ; const char * file path / text / NULL
    EndStructure

    Structure SDL_ClipboardEvent Align #PB_Structure_AlignC
        type.l
        reserved.l
        timestamp.q
        owner.b                 ; bool
        num_mime_types.l        ; Sint32  - NOTE: not in #PB_Structure_AlignC's natural slot, follows bool with 3 bytes padding
        *mime_types             ; const char ** - array of UTF-8 cstrs
    EndStructure

    ; The SDL_Event union is exactly 128 bytes. All variants share the 16-byte
    ; common header (type, reserved, timestamp), then diverge.
    Structure SDL_Event Align #PB_Structure_AlignC
        StructureUnion
            type.l                                   ; quick access (overlaps common\type)
            common.SDL_CommonEvent
            display.SDL_DisplayEvent
            window.SDL_WindowEvent
            kdevice.SDL_KeyboardDeviceEvent
            key.SDL_KeyboardEvent
            edit.SDL_TextEditingEvent
            edit_candidates.SDL_TextEditingCandidatesEvent
            text.SDL_TextInputEvent
            mdevice.SDL_MouseDeviceEvent
            motion.SDL_MouseMotionEvent
            button.SDL_MouseButtonEvent
            wheel.SDL_MouseWheelEvent
            jdevice.SDL_JoyDeviceEvent
            jaxis.SDL_JoyAxisEvent
            jball.SDL_JoyBallEvent
            jhat.SDL_JoyHatEvent
            jbutton.SDL_JoyButtonEvent
            jbattery.SDL_JoyBatteryEvent
            gdevice.SDL_GamepadDeviceEvent
            gaxis.SDL_GamepadAxisEvent
            gbutton.SDL_GamepadButtonEvent
            gtouchpad.SDL_GamepadTouchpadEvent
            gsensor.SDL_GamepadSensorEvent
            gcapsense.SDL_GamepadCapSenseEvent
            adevice.SDL_AudioDeviceEvent
            cdevice.SDL_CameraDeviceEvent
            sensor.SDL_SensorEvent
            quit.SDL_QuitEvent
            user.SDL_UserEvent
            tfinger.SDL_TouchFingerEvent
            pinch.SDL_PinchFingerEvent
            pproximity.SDL_PenProximityEvent
            ptouch.SDL_PenTouchEvent
            pmotion.SDL_PenMotionEvent
            pbutton.SDL_PenButtonEvent
            paxis.SDL_PenAxisEvent
            render.SDL_RenderEvent
            drop.SDL_DropEvent
            clipboard.SDL_ClipboardEvent
            padding.b[128]                          ; locks the union size at 128 bytes
        EndStructureUnion
    EndStructure
    ;}

    ;{ Scancodes (SDL_scancode.h - SDL_Scancode enum, physical key positions, Uint32)
    #SDL_SCANCODE_UNKNOWN = 0

    ; USB usage page 0x07
    #SDL_SCANCODE_A = 4
    #SDL_SCANCODE_B = 5
    #SDL_SCANCODE_C = 6
    #SDL_SCANCODE_D = 7
    #SDL_SCANCODE_E = 8
    #SDL_SCANCODE_F = 9
    #SDL_SCANCODE_G = 10
    #SDL_SCANCODE_H = 11
    #SDL_SCANCODE_I = 12
    #SDL_SCANCODE_J = 13
    #SDL_SCANCODE_K = 14
    #SDL_SCANCODE_L = 15
    #SDL_SCANCODE_M = 16
    #SDL_SCANCODE_N = 17
    #SDL_SCANCODE_O = 18
    #SDL_SCANCODE_P = 19
    #SDL_SCANCODE_Q = 20
    #SDL_SCANCODE_R = 21
    #SDL_SCANCODE_S = 22
    #SDL_SCANCODE_T = 23
    #SDL_SCANCODE_U = 24
    #SDL_SCANCODE_V = 25
    #SDL_SCANCODE_W = 26
    #SDL_SCANCODE_X = 27
    #SDL_SCANCODE_Y = 28
    #SDL_SCANCODE_Z = 29

    #SDL_SCANCODE_1 = 30
    #SDL_SCANCODE_2 = 31
    #SDL_SCANCODE_3 = 32
    #SDL_SCANCODE_4 = 33
    #SDL_SCANCODE_5 = 34
    #SDL_SCANCODE_6 = 35
    #SDL_SCANCODE_7 = 36
    #SDL_SCANCODE_8 = 37
    #SDL_SCANCODE_9 = 38
    #SDL_SCANCODE_0 = 39

    #SDL_SCANCODE_RETURN     = 40
    #SDL_SCANCODE_ESCAPE     = 41
    #SDL_SCANCODE_BACKSPACE  = 42
    #SDL_SCANCODE_TAB        = 43
    #SDL_SCANCODE_SPACE      = 44

    #SDL_SCANCODE_MINUS        = 45
    #SDL_SCANCODE_EQUALS       = 46
    #SDL_SCANCODE_LEFTBRACKET  = 47
    #SDL_SCANCODE_RIGHTBRACKET = 48
    #SDL_SCANCODE_BACKSLASH    = 49
    #SDL_SCANCODE_NONUSHASH    = 50
    #SDL_SCANCODE_SEMICOLON    = 51
    #SDL_SCANCODE_APOSTROPHE   = 52
    #SDL_SCANCODE_GRAVE        = 53
    #SDL_SCANCODE_COMMA        = 54
    #SDL_SCANCODE_PERIOD       = 55
    #SDL_SCANCODE_SLASH        = 56

    #SDL_SCANCODE_CAPSLOCK = 57

    #SDL_SCANCODE_F1  = 58
    #SDL_SCANCODE_F2  = 59
    #SDL_SCANCODE_F3  = 60
    #SDL_SCANCODE_F4  = 61
    #SDL_SCANCODE_F5  = 62
    #SDL_SCANCODE_F6  = 63
    #SDL_SCANCODE_F7  = 64
    #SDL_SCANCODE_F8  = 65
    #SDL_SCANCODE_F9  = 66
    #SDL_SCANCODE_F10 = 67
    #SDL_SCANCODE_F11 = 68
    #SDL_SCANCODE_F12 = 69

    #SDL_SCANCODE_PRINTSCREEN  = 70
    #SDL_SCANCODE_SCROLLLOCK   = 71
    #SDL_SCANCODE_PAUSE        = 72
    #SDL_SCANCODE_INSERT       = 73
    #SDL_SCANCODE_HOME         = 74
    #SDL_SCANCODE_PAGEUP       = 75
    #SDL_SCANCODE_DELETE       = 76
    #SDL_SCANCODE_END          = 77
    #SDL_SCANCODE_PAGEDOWN     = 78
    #SDL_SCANCODE_RIGHT        = 79
    #SDL_SCANCODE_LEFT         = 80
    #SDL_SCANCODE_DOWN         = 81
    #SDL_SCANCODE_UP           = 82

    #SDL_SCANCODE_NUMLOCKCLEAR = 83
    #SDL_SCANCODE_KP_DIVIDE    = 84
    #SDL_SCANCODE_KP_MULTIPLY  = 85
    #SDL_SCANCODE_KP_MINUS     = 86
    #SDL_SCANCODE_KP_PLUS      = 87
    #SDL_SCANCODE_KP_ENTER     = 88
    #SDL_SCANCODE_KP_1         = 89
    #SDL_SCANCODE_KP_2         = 90
    #SDL_SCANCODE_KP_3         = 91
    #SDL_SCANCODE_KP_4         = 92
    #SDL_SCANCODE_KP_5         = 93
    #SDL_SCANCODE_KP_6         = 94
    #SDL_SCANCODE_KP_7         = 95
    #SDL_SCANCODE_KP_8         = 96
    #SDL_SCANCODE_KP_9         = 97
    #SDL_SCANCODE_KP_0         = 98
    #SDL_SCANCODE_KP_PERIOD    = 99

    #SDL_SCANCODE_NONUSBACKSLASH = 100
    #SDL_SCANCODE_APPLICATION    = 101
    #SDL_SCANCODE_POWER          = 102
    #SDL_SCANCODE_KP_EQUALS      = 103
    #SDL_SCANCODE_F13            = 104
    #SDL_SCANCODE_F14            = 105
    #SDL_SCANCODE_F15            = 106
    #SDL_SCANCODE_F16            = 107
    #SDL_SCANCODE_F17            = 108
    #SDL_SCANCODE_F18            = 109
    #SDL_SCANCODE_F19            = 110
    #SDL_SCANCODE_F20            = 111
    #SDL_SCANCODE_F21            = 112
    #SDL_SCANCODE_F22            = 113
    #SDL_SCANCODE_F23            = 114
    #SDL_SCANCODE_F24            = 115
    #SDL_SCANCODE_EXECUTE        = 116
    #SDL_SCANCODE_HELP           = 117
    #SDL_SCANCODE_MENU           = 118
    #SDL_SCANCODE_SELECT         = 119
    #SDL_SCANCODE_STOP           = 120
    #SDL_SCANCODE_AGAIN          = 121
    #SDL_SCANCODE_UNDO           = 122
    #SDL_SCANCODE_CUT            = 123
    #SDL_SCANCODE_COPY           = 124
    #SDL_SCANCODE_PASTE          = 125
    #SDL_SCANCODE_FIND           = 126
    #SDL_SCANCODE_MUTE           = 127
    #SDL_SCANCODE_VOLUMEUP       = 128
    #SDL_SCANCODE_VOLUMEDOWN     = 129

    #SDL_SCANCODE_KP_COMMA       = 133
    #SDL_SCANCODE_KP_EQUALSAS400 = 134

    #SDL_SCANCODE_INTERNATIONAL1 = 135
    #SDL_SCANCODE_INTERNATIONAL2 = 136
    #SDL_SCANCODE_INTERNATIONAL3 = 137
    #SDL_SCANCODE_INTERNATIONAL4 = 138
    #SDL_SCANCODE_INTERNATIONAL5 = 139
    #SDL_SCANCODE_INTERNATIONAL6 = 140
    #SDL_SCANCODE_INTERNATIONAL7 = 141
    #SDL_SCANCODE_INTERNATIONAL8 = 142
    #SDL_SCANCODE_INTERNATIONAL9 = 143
    #SDL_SCANCODE_LANG1 = 144
    #SDL_SCANCODE_LANG2 = 145
    #SDL_SCANCODE_LANG3 = 146
    #SDL_SCANCODE_LANG4 = 147
    #SDL_SCANCODE_LANG5 = 148
    #SDL_SCANCODE_LANG6 = 149
    #SDL_SCANCODE_LANG7 = 150
    #SDL_SCANCODE_LANG8 = 151
    #SDL_SCANCODE_LANG9 = 152

    #SDL_SCANCODE_ALTERASE   = 153
    #SDL_SCANCODE_SYSREQ     = 154
    #SDL_SCANCODE_CANCEL     = 155
    #SDL_SCANCODE_CLEAR      = 156
    #SDL_SCANCODE_PRIOR      = 157
    #SDL_SCANCODE_RETURN2    = 158
    #SDL_SCANCODE_SEPARATOR  = 159
    #SDL_SCANCODE_OUT        = 160
    #SDL_SCANCODE_OPER       = 161
    #SDL_SCANCODE_CLEARAGAIN = 162
    #SDL_SCANCODE_CRSEL      = 163
    #SDL_SCANCODE_EXSEL      = 164

    #SDL_SCANCODE_KP_00              = 176
    #SDL_SCANCODE_KP_000             = 177
    #SDL_SCANCODE_THOUSANDSSEPARATOR = 178
    #SDL_SCANCODE_DECIMALSEPARATOR   = 179
    #SDL_SCANCODE_CURRENCYUNIT       = 180
    #SDL_SCANCODE_CURRENCYSUBUNIT    = 181
    #SDL_SCANCODE_KP_LEFTPAREN       = 182
    #SDL_SCANCODE_KP_RIGHTPAREN      = 183
    #SDL_SCANCODE_KP_LEFTBRACE       = 184
    #SDL_SCANCODE_KP_RIGHTBRACE      = 185
    #SDL_SCANCODE_KP_TAB             = 186
    #SDL_SCANCODE_KP_BACKSPACE       = 187
    #SDL_SCANCODE_KP_A               = 188
    #SDL_SCANCODE_KP_B               = 189
    #SDL_SCANCODE_KP_C               = 190
    #SDL_SCANCODE_KP_D               = 191
    #SDL_SCANCODE_KP_E               = 192
    #SDL_SCANCODE_KP_F               = 193
    #SDL_SCANCODE_KP_XOR             = 194
    #SDL_SCANCODE_KP_POWER           = 195
    #SDL_SCANCODE_KP_PERCENT         = 196
    #SDL_SCANCODE_KP_LESS            = 197
    #SDL_SCANCODE_KP_GREATER         = 198
    #SDL_SCANCODE_KP_AMPERSAND       = 199
    #SDL_SCANCODE_KP_DBLAMPERSAND    = 200
    #SDL_SCANCODE_KP_VERTICALBAR     = 201
    #SDL_SCANCODE_KP_DBLVERTICALBAR  = 202
    #SDL_SCANCODE_KP_COLON           = 203
    #SDL_SCANCODE_KP_HASH            = 204
    #SDL_SCANCODE_KP_SPACE           = 205
    #SDL_SCANCODE_KP_AT              = 206
    #SDL_SCANCODE_KP_EXCLAM          = 207
    #SDL_SCANCODE_KP_MEMSTORE        = 208
    #SDL_SCANCODE_KP_MEMRECALL       = 209
    #SDL_SCANCODE_KP_MEMCLEAR        = 210
    #SDL_SCANCODE_KP_MEMADD          = 211
    #SDL_SCANCODE_KP_MEMSUBTRACT     = 212
    #SDL_SCANCODE_KP_MEMMULTIPLY     = 213
    #SDL_SCANCODE_KP_MEMDIVIDE       = 214
    #SDL_SCANCODE_KP_PLUSMINUS       = 215
    #SDL_SCANCODE_KP_CLEAR           = 216
    #SDL_SCANCODE_KP_CLEARENTRY      = 217
    #SDL_SCANCODE_KP_BINARY          = 218
    #SDL_SCANCODE_KP_OCTAL           = 219
    #SDL_SCANCODE_KP_DECIMAL         = 220
    #SDL_SCANCODE_KP_HEXADECIMAL     = 221

    #SDL_SCANCODE_LCTRL  = 224
    #SDL_SCANCODE_LSHIFT = 225
    #SDL_SCANCODE_LALT   = 226
    #SDL_SCANCODE_LGUI   = 227
    #SDL_SCANCODE_RCTRL  = 228
    #SDL_SCANCODE_RSHIFT = 229
    #SDL_SCANCODE_RALT   = 230
    #SDL_SCANCODE_RGUI   = 231

    #SDL_SCANCODE_MODE = 257

    ; USB usage page 0x0C (consumer page)
    #SDL_SCANCODE_SLEEP             = 258
    #SDL_SCANCODE_WAKE              = 259
    #SDL_SCANCODE_CHANNEL_INCREMENT = 260
    #SDL_SCANCODE_CHANNEL_DECREMENT = 261

    #SDL_SCANCODE_MEDIA_PLAY           = 262
    #SDL_SCANCODE_MEDIA_PAUSE          = 263
    #SDL_SCANCODE_MEDIA_RECORD         = 264
    #SDL_SCANCODE_MEDIA_FAST_FORWARD   = 265
    #SDL_SCANCODE_MEDIA_REWIND         = 266
    #SDL_SCANCODE_MEDIA_NEXT_TRACK     = 267
    #SDL_SCANCODE_MEDIA_PREVIOUS_TRACK = 268
    #SDL_SCANCODE_MEDIA_STOP           = 269
    #SDL_SCANCODE_MEDIA_EJECT          = 270
    #SDL_SCANCODE_MEDIA_PLAY_PAUSE     = 271
    #SDL_SCANCODE_MEDIA_SELECT         = 272

    #SDL_SCANCODE_AC_NEW        = 273
    #SDL_SCANCODE_AC_OPEN       = 274
    #SDL_SCANCODE_AC_CLOSE      = 275
    #SDL_SCANCODE_AC_EXIT       = 276
    #SDL_SCANCODE_AC_SAVE       = 277
    #SDL_SCANCODE_AC_PRINT      = 278
    #SDL_SCANCODE_AC_PROPERTIES = 279
    #SDL_SCANCODE_AC_SEARCH     = 280
    #SDL_SCANCODE_AC_HOME       = 281
    #SDL_SCANCODE_AC_BACK       = 282
    #SDL_SCANCODE_AC_FORWARD    = 283
    #SDL_SCANCODE_AC_STOP       = 284
    #SDL_SCANCODE_AC_REFRESH    = 285
    #SDL_SCANCODE_AC_BOOKMARKS  = 286

    ; Mobile keys
    #SDL_SCANCODE_SOFTLEFT  = 287
    #SDL_SCANCODE_SOFTRIGHT = 288
    #SDL_SCANCODE_CALL      = 289
    #SDL_SCANCODE_ENDCALL   = 290

    #SDL_SCANCODE_RESERVED = 400   ; 400-500 reserved for dynamic keycodes
    #SDL_SCANCODE_COUNT    = 512   ; not a key, array-size sentinel
    ;}

    ;{ Keycodes (SDL_keycode.h - SDL_Keycode, Uint32)
    ; Keycodes are layout-dependent virtual keys. Printable keys use their unicode codepoint;
    ; non-printables use SDL_SCANCODE_TO_KEYCODE(scancode) = scancode | SDLK_SCANCODE_MASK.
    #SDLK_EXTENDED_MASK = $20000000   ; (1 << 29)
    #SDLK_SCANCODE_MASK = $40000000   ; (1 << 30)

    #SDLK_UNKNOWN          = $00000000
    #SDLK_RETURN           = $0000000D   ; '\r'
    #SDLK_ESCAPE           = $0000001B
    #SDLK_BACKSPACE        = $00000008
    #SDLK_TAB              = $00000009
    #SDLK_SPACE            = $00000020
    #SDLK_EXCLAIM          = $00000021   ; '!'
    #SDLK_DBLAPOSTROPHE    = $00000022   ; '"'
    #SDLK_HASH             = $00000023
    #SDLK_DOLLAR           = $00000024
    #SDLK_PERCENT          = $00000025
    #SDLK_AMPERSAND        = $00000026
    #SDLK_APOSTROPHE       = $00000027
    #SDLK_LEFTPAREN        = $00000028
    #SDLK_RIGHTPAREN       = $00000029
    #SDLK_ASTERISK         = $0000002A
    #SDLK_PLUS             = $0000002B
    #SDLK_COMMA            = $0000002C
    #SDLK_MINUS            = $0000002D
    #SDLK_PERIOD           = $0000002E
    #SDLK_SLASH            = $0000002F
    #SDLK_0                = $00000030
    #SDLK_1                = $00000031
    #SDLK_2                = $00000032
    #SDLK_3                = $00000033
    #SDLK_4                = $00000034
    #SDLK_5                = $00000035
    #SDLK_6                = $00000036
    #SDLK_7                = $00000037
    #SDLK_8                = $00000038
    #SDLK_9                = $00000039
    #SDLK_COLON            = $0000003A
    #SDLK_SEMICOLON        = $0000003B
    #SDLK_LESS             = $0000003C
    #SDLK_EQUALS           = $0000003D
    #SDLK_GREATER          = $0000003E
    #SDLK_QUESTION         = $0000003F
    #SDLK_AT               = $00000040
    #SDLK_LEFTBRACKET      = $0000005B
    #SDLK_BACKSLASH        = $0000005C
    #SDLK_RIGHTBRACKET     = $0000005D
    #SDLK_CARET            = $0000005E
    #SDLK_UNDERSCORE       = $0000005F
    #SDLK_GRAVE            = $00000060
    #SDLK_A                = $00000061
    #SDLK_B                = $00000062
    #SDLK_C                = $00000063
    #SDLK_D                = $00000064
    #SDLK_E                = $00000065
    #SDLK_F                = $00000066
    #SDLK_G                = $00000067
    #SDLK_H                = $00000068
    #SDLK_I                = $00000069
    #SDLK_J                = $0000006A
    #SDLK_K                = $0000006B
    #SDLK_L                = $0000006C
    #SDLK_M                = $0000006D
    #SDLK_N                = $0000006E
    #SDLK_O                = $0000006F
    #SDLK_P                = $00000070
    #SDLK_Q                = $00000071
    #SDLK_R                = $00000072
    #SDLK_S                = $00000073
    #SDLK_T                = $00000074
    #SDLK_U                = $00000075
    #SDLK_V                = $00000076
    #SDLK_W                = $00000077
    #SDLK_X                = $00000078
    #SDLK_Y                = $00000079
    #SDLK_Z                = $0000007A
    #SDLK_LEFTBRACE        = $0000007B
    #SDLK_PIPE             = $0000007C
    #SDLK_RIGHTBRACE       = $0000007D
    #SDLK_TILDE            = $0000007E
    #SDLK_DELETE           = $0000007F
    #SDLK_PLUSMINUS        = $000000B1

    ; Mapped keycodes (SDLK_SCANCODE_MASK | corresponding scancode)
    #SDLK_CAPSLOCK         = $40000039
    #SDLK_F1               = $4000003A
    #SDLK_F2               = $4000003B
    #SDLK_F3               = $4000003C
    #SDLK_F4               = $4000003D
    #SDLK_F5               = $4000003E
    #SDLK_F6               = $4000003F
    #SDLK_F7               = $40000040
    #SDLK_F8               = $40000041
    #SDLK_F9               = $40000042
    #SDLK_F10              = $40000043
    #SDLK_F11              = $40000044
    #SDLK_F12              = $40000045
    #SDLK_PRINTSCREEN      = $40000046
    #SDLK_SCROLLLOCK       = $40000047
    #SDLK_PAUSE            = $40000048
    #SDLK_INSERT           = $40000049
    #SDLK_HOME             = $4000004A
    #SDLK_PAGEUP           = $4000004B
    #SDLK_END              = $4000004D
    #SDLK_PAGEDOWN         = $4000004E
    #SDLK_RIGHT            = $4000004F
    #SDLK_LEFT             = $40000050
    #SDLK_DOWN             = $40000051
    #SDLK_UP               = $40000052
    #SDLK_NUMLOCKCLEAR     = $40000053
    #SDLK_KP_DIVIDE        = $40000054
    #SDLK_KP_MULTIPLY      = $40000055
    #SDLK_KP_MINUS         = $40000056
    #SDLK_KP_PLUS          = $40000057
    #SDLK_KP_ENTER         = $40000058
    #SDLK_KP_1             = $40000059
    #SDLK_KP_2             = $4000005A
    #SDLK_KP_3             = $4000005B
    #SDLK_KP_4             = $4000005C
    #SDLK_KP_5             = $4000005D
    #SDLK_KP_6             = $4000005E
    #SDLK_KP_7             = $4000005F
    #SDLK_KP_8             = $40000060
    #SDLK_KP_9             = $40000061
    #SDLK_KP_0             = $40000062
    #SDLK_KP_PERIOD        = $40000063
    #SDLK_APPLICATION      = $40000065
    #SDLK_POWER            = $40000066
    #SDLK_KP_EQUALS        = $40000067
    #SDLK_F13              = $40000068
    #SDLK_F14              = $40000069
    #SDLK_F15              = $4000006A
    #SDLK_F16              = $4000006B
    #SDLK_F17              = $4000006C
    #SDLK_F18              = $4000006D
    #SDLK_F19              = $4000006E
    #SDLK_F20              = $4000006F
    #SDLK_F21              = $40000070
    #SDLK_F22              = $40000071
    #SDLK_F23              = $40000072
    #SDLK_F24              = $40000073
    #SDLK_EXECUTE          = $40000074
    #SDLK_HELP             = $40000075
    #SDLK_MENU             = $40000076
    #SDLK_SELECT           = $40000077
    #SDLK_STOP             = $40000078
    #SDLK_AGAIN            = $40000079
    #SDLK_UNDO             = $4000007A
    #SDLK_CUT              = $4000007B
    #SDLK_COPY             = $4000007C
    #SDLK_PASTE            = $4000007D
    #SDLK_FIND             = $4000007E
    #SDLK_MUTE             = $4000007F
    #SDLK_VOLUMEUP         = $40000080
    #SDLK_VOLUMEDOWN       = $40000081
    #SDLK_KP_COMMA         = $40000085
    #SDLK_KP_EQUALSAS400   = $40000086
    #SDLK_ALTERASE         = $40000099
    #SDLK_SYSREQ           = $4000009A
    #SDLK_CANCEL           = $4000009B
    #SDLK_CLEAR            = $4000009C
    #SDLK_PRIOR            = $4000009D
    #SDLK_RETURN2          = $4000009E
    #SDLK_SEPARATOR        = $4000009F
    #SDLK_OUT              = $400000A0
    #SDLK_OPER             = $400000A1
    #SDLK_CLEARAGAIN       = $400000A2
    #SDLK_CRSEL            = $400000A3
    #SDLK_EXSEL            = $400000A4
    #SDLK_KP_00            = $400000B0
    #SDLK_KP_000           = $400000B1
    #SDLK_THOUSANDSSEPARATOR = $400000B2
    #SDLK_DECIMALSEPARATOR = $400000B3
    #SDLK_CURRENCYUNIT     = $400000B4
    #SDLK_CURRENCYSUBUNIT  = $400000B5
    #SDLK_KP_LEFTPAREN     = $400000B6
    #SDLK_KP_RIGHTPAREN    = $400000B7
    #SDLK_KP_LEFTBRACE     = $400000B8
    #SDLK_KP_RIGHTBRACE    = $400000B9
    #SDLK_KP_TAB           = $400000BA
    #SDLK_KP_BACKSPACE     = $400000BB
    #SDLK_KP_A             = $400000BC
    #SDLK_KP_B             = $400000BD
    #SDLK_KP_C             = $400000BE
    #SDLK_KP_D             = $400000BF
    #SDLK_KP_E             = $400000C0
    #SDLK_KP_F             = $400000C1
    #SDLK_KP_XOR           = $400000C2
    #SDLK_KP_POWER         = $400000C3
    #SDLK_KP_PERCENT       = $400000C4
    #SDLK_KP_LESS          = $400000C5
    #SDLK_KP_GREATER       = $400000C6
    #SDLK_KP_AMPERSAND     = $400000C7
    #SDLK_KP_DBLAMPERSAND  = $400000C8
    #SDLK_KP_VERTICALBAR   = $400000C9
    #SDLK_KP_DBLVERTICALBAR= $400000CA
    #SDLK_KP_COLON         = $400000CB
    #SDLK_KP_HASH          = $400000CC
    #SDLK_KP_SPACE         = $400000CD
    #SDLK_KP_AT            = $400000CE
    #SDLK_KP_EXCLAM        = $400000CF
    #SDLK_KP_MEMSTORE      = $400000D0
    #SDLK_KP_MEMRECALL     = $400000D1
    #SDLK_KP_MEMCLEAR      = $400000D2
    #SDLK_KP_MEMADD        = $400000D3
    #SDLK_KP_MEMSUBTRACT   = $400000D4
    #SDLK_KP_MEMMULTIPLY   = $400000D5
    #SDLK_KP_MEMDIVIDE     = $400000D6
    #SDLK_KP_PLUSMINUS     = $400000D7
    #SDLK_KP_CLEAR         = $400000D8
    #SDLK_KP_CLEARENTRY    = $400000D9
    #SDLK_KP_BINARY        = $400000DA
    #SDLK_KP_OCTAL         = $400000DB
    #SDLK_KP_DECIMAL       = $400000DC
    #SDLK_KP_HEXADECIMAL   = $400000DD
    #SDLK_LCTRL            = $400000E0
    #SDLK_LSHIFT           = $400000E1
    #SDLK_LALT             = $400000E2
    #SDLK_LGUI             = $400000E3
    #SDLK_RCTRL            = $400000E4
    #SDLK_RSHIFT           = $400000E5
    #SDLK_RALT             = $400000E6
    #SDLK_RGUI             = $400000E7
    #SDLK_MODE             = $40000101
    #SDLK_SLEEP            = $40000102
    #SDLK_WAKE             = $40000103
    #SDLK_CHANNEL_INCREMENT = $40000104
    #SDLK_CHANNEL_DECREMENT = $40000105
    #SDLK_MEDIA_PLAY           = $40000106
    #SDLK_MEDIA_PAUSE          = $40000107
    #SDLK_MEDIA_RECORD         = $40000108
    #SDLK_MEDIA_FAST_FORWARD   = $40000109
    #SDLK_MEDIA_REWIND         = $4000010A
    #SDLK_MEDIA_NEXT_TRACK     = $4000010B
    #SDLK_MEDIA_PREVIOUS_TRACK = $4000010C
    #SDLK_MEDIA_STOP           = $4000010D
    #SDLK_MEDIA_EJECT          = $4000010E
    #SDLK_MEDIA_PLAY_PAUSE     = $4000010F
    #SDLK_MEDIA_SELECT         = $40000110
    #SDLK_AC_NEW          = $40000111
    #SDLK_AC_OPEN         = $40000112
    #SDLK_AC_CLOSE        = $40000113
    #SDLK_AC_EXIT         = $40000114
    #SDLK_AC_SAVE         = $40000115
    #SDLK_AC_PRINT        = $40000116
    #SDLK_AC_PROPERTIES   = $40000117
    #SDLK_AC_SEARCH       = $40000118
    #SDLK_AC_HOME         = $40000119
    #SDLK_AC_BACK         = $4000011A
    #SDLK_AC_FORWARD      = $4000011B
    #SDLK_AC_STOP         = $4000011C
    #SDLK_AC_REFRESH      = $4000011D
    #SDLK_AC_BOOKMARKS    = $4000011E
    #SDLK_SOFTLEFT        = $4000011F
    #SDLK_SOFTRIGHT       = $40000120
    #SDLK_CALL            = $40000121
    #SDLK_ENDCALL         = $40000122

    ; Extended keys (use SDLK_EXTENDED_MASK)
    #SDLK_LEFT_TAB          = $20000001
    #SDLK_LEVEL5_SHIFT      = $20000002
    #SDLK_MULTI_KEY_COMPOSE = $20000003
    #SDLK_LMETA             = $20000004
    #SDLK_RMETA             = $20000005
    #SDLK_LHYPER            = $20000006
    #SDLK_RHYPER            = $20000007
    ;}

    ;{ Keymod flags (SDL_keycode.h - SDL_Keymod, Uint16, OR-combined)
    #SDL_KMOD_NONE   = $0000
    #SDL_KMOD_LSHIFT = $0001
    #SDL_KMOD_RSHIFT = $0002
    #SDL_KMOD_LEVEL5 = $0004
    #SDL_KMOD_LCTRL  = $0040
    #SDL_KMOD_RCTRL  = $0080
    #SDL_KMOD_LALT   = $0100
    #SDL_KMOD_RALT   = $0200
    #SDL_KMOD_LGUI   = $0400
    #SDL_KMOD_RGUI   = $0800
    #SDL_KMOD_NUM    = $1000
    #SDL_KMOD_CAPS   = $2000
    #SDL_KMOD_MODE   = $4000
    #SDL_KMOD_SCROLL = $8000

    ; Combined "any side" masks
    #SDL_KMOD_CTRL  = #SDL_KMOD_LCTRL  | #SDL_KMOD_RCTRL    ; $00C0
    #SDL_KMOD_SHIFT = #SDL_KMOD_LSHIFT | #SDL_KMOD_RSHIFT   ; $0003
    #SDL_KMOD_ALT   = #SDL_KMOD_LALT   | #SDL_KMOD_RALT     ; $0300
    #SDL_KMOD_GUI   = #SDL_KMOD_LGUI   | #SDL_KMOD_RGUI     ; $0C00
    ;}

    ;{ Assertion state (SDL_assert.h - SDL_AssertState enum, the handler's return value)
    #SDL_ASSERTION_RETRY         = 0   ; retry the assert immediately
    #SDL_ASSERTION_BREAK         = 1   ; trigger debugger breakpoint
    #SDL_ASSERTION_ABORT         = 2   ; terminate the program
    #SDL_ASSERTION_IGNORE        = 3   ; ignore this trigger
    #SDL_ASSERTION_ALWAYS_IGNORE = 4   ; ignore this assert from now on
    ;}

    ;{ Assertion data record (SDL_assert.h - SDL_AssertData struct; linked list)
    Structure SDL_AssertData Align #PB_Structure_AlignC
        always_ignore.b          ; bool - 1 byte (compiler pads to next 4-byte boundary)
        trigger_count.l          ; unsigned int
        *condition               ; const char *
        *filename                ; const char *
        linenum.l                ; int
        *function                ; const char *
        *next.SDL_AssertData     ; const struct SDL_AssertData *
    EndStructure
    ;}

    ;{ Property type (SDL_properties.h - SDL_PropertyType enum)
    #SDL_PROPERTY_TYPE_INVALID = 0
    #SDL_PROPERTY_TYPE_POINTER = 1
    #SDL_PROPERTY_TYPE_STRING  = 2
    #SDL_PROPERTY_TYPE_NUMBER  = 3
    #SDL_PROPERTY_TYPE_FLOAT   = 4
    #SDL_PROPERTY_TYPE_BOOLEAN = 5
    ;}

    ;{ Properties built-in keys (SDL_properties.h)
    #SDL_PROP_NAME_STRING = "SDL.name"
    ;}

    ;{ Log priority (SDL_log.h - SDL_LogPriority enum)
    #SDL_LOG_PRIORITY_INVALID  = 0
    #SDL_LOG_PRIORITY_TRACE    = 1
    #SDL_LOG_PRIORITY_VERBOSE  = 2
    #SDL_LOG_PRIORITY_DEBUG    = 3
    #SDL_LOG_PRIORITY_INFO     = 4
    #SDL_LOG_PRIORITY_WARN     = 5
    #SDL_LOG_PRIORITY_ERROR    = 6
    #SDL_LOG_PRIORITY_CRITICAL = 7
    #SDL_LOG_PRIORITY_COUNT    = 8
    ;}

    ;{ Log category (SDL_log.h - SDL_LogCategory enum). Values >= #SDL_LOG_CATEGORY_CUSTOM are app-defined.
    #SDL_LOG_CATEGORY_APPLICATION = 0
    #SDL_LOG_CATEGORY_ERROR       = 1
    #SDL_LOG_CATEGORY_ASSERT      = 2
    #SDL_LOG_CATEGORY_SYSTEM      = 3
    #SDL_LOG_CATEGORY_AUDIO       = 4
    #SDL_LOG_CATEGORY_VIDEO       = 5
    #SDL_LOG_CATEGORY_RENDER      = 6
    #SDL_LOG_CATEGORY_INPUT       = 7
    #SDL_LOG_CATEGORY_TEST        = 8
    #SDL_LOG_CATEGORY_GPU         = 9
    #SDL_LOG_CATEGORY_CUSTOM      = 19
    ;}

    ;{ Hint priority (SDL_hints.h - SDL_HintPriority enum)
    #SDL_HINT_DEFAULT  = 0
    #SDL_HINT_NORMAL   = 1
    #SDL_HINT_OVERRIDE = 2
    ;}

    ;{ Init (SDL_init.h)
    Declare.b Init(Flags.l)
    Declare   Quit()
    Declare.b InitSubSystem(Flags.l)
    Declare   QuitSubSystem(Flags.l)
    Declare.l WasInit(Flags.l)
    Declare.b SetAppMetadata(AppName.s, AppVersion.s, AppIdentifier.s)
    Declare.b SetAppMetadataProperty(Name.s, Value.s)
    Declare.s GetAppMetadataProperty(Name.s)
    Declare.b IsMainThread()
    Declare.b RunOnMainThread(*Callback, *UserData, WaitComplete.b)
    ;}

    ;{ Log (SDL_log.h)
    ; Note: SDL_Log() is wrapped as LogApp() because PB reserves Log() (natural-log built-in).
    ;       LogApp() = log INFO to APPLICATION, exactly matching C SDL_Log behavior.
    Declare   LogApp(Message.s)
    Declare   LogTrace(Category.l, Message.s)
    Declare   LogVerbose(Category.l, Message.s)
    Declare   LogDebug(Category.l, Message.s)
    Declare   LogInfo(Category.l, Message.s)
    Declare   LogWarn(Category.l, Message.s)
    Declare   LogError(Category.l, Message.s)
    Declare   LogCritical(Category.l, Message.s)
    Declare   LogMessage(Category.l, Priority.l, Message.s)
    Declare.l GetLogPriority(Category.l)
    Declare   SetLogPriority(Category.l, Priority.l)
    Declare   SetLogPriorities(Priority.l)
    Declare   ResetLogPriorities()
    Declare.b SetLogPriorityPrefix(Priority.l, Prefix.s)
    Declare   GetLogOutputFunction(*OutCallback, *OutUserData)
    Declare   SetLogOutputFunction(*Callback, *UserData)
    Declare.i GetDefaultLogOutputFunction()
    ;}

    ;{ SDL_free (SDL_stdinc.h) - frees pointers returned by SDL (e.g. GetKeyboards, GetMice)
    Declare FreeMem(*Pointer)
    ;}

    ;{ Keyboard (SDL_keyboard.h)
    Declare.b HasKeyboard()
    Declare.b HasScreenKeyboardSupport()
    Declare.i GetKeyboards(*OutCount)               ; returns SDL_KeyboardID *, caller must FreeMem it
    Declare.s GetKeyboardNameForID(InstanceID.l)
    Declare.i GetKeyboardFocus()                    ; returns SDL_Window *
    Declare.i GetKeyboardState(*OutNumKeys)         ; returns const bool * (read with PeekB)
    Declare   ResetKeyboard()
    Declare.w GetModState()
    Declare   SetModState(ModState.w)
    Declare.l GetKeyFromScancode(Scancode.l, ModState.w, KeyEvent.b)
    Declare.l GetScancodeFromKey(Key.l, *OutModState)
    Declare.b SetScancodeName(Scancode.l, *Name)    ; name stored by SDL - pass stable UTF-8 cstr
    Declare.s GetScancodeName(Scancode.l)
    Declare.l GetScancodeFromName(Name.s)
    Declare.s GetKeyName(Key.l)
    Declare.l GetKeyFromName(Name.s)
    Declare.b StartTextInput(*Window)
    Declare.b StartTextInputWithProperties(*Window, Props.l)
    Declare.b StopTextInput(*Window)
    Declare.b TextInputActive(*Window)
    Declare.b ClearComposition(*Window)
    Declare.b SetTextInputArea(*Window, *Rect.SDL_Rect, Cursor.l)
    Declare.b GetTextInputArea(*Window, *OutRect.SDL_Rect, *OutCursor)
    Declare.b ScreenKeyboardShown(*Window)
    ;}

    ;{ Touch (SDL_touch.h)
    Declare.i GetTouchDevices(*OutCount)         ; SDL_TouchID *, FreeMem when done
    Declare.s GetTouchDeviceName(TouchID.q)
    Declare.l GetTouchDeviceType(TouchID.q)
    Declare.i GetTouchFingers(TouchID.q, *OutCount)  ; SDL_Finger **, FreeMem the outer
    ;}

    ;{ Pen (SDL_pen.h)
    Declare.l GetPenDeviceType(PenID.l)
    ;}

    ;{ Sensor (SDL_sensor.h)
    Declare.i GetSensors(*OutCount)              ; SDL_SensorID *, FreeMem when done
    Declare.s GetSensorNameForID(InstanceID.l)
    Declare.l GetSensorTypeForID(InstanceID.l)
    Declare.l GetSensorNonPortableTypeForID(InstanceID.l)
    Declare.i OpenSensor(InstanceID.l)
    Declare.i GetSensorFromID(InstanceID.l)
    Declare.l GetSensorProperties(*Sensor)
    Declare.l GetSensorID(*Sensor)
    Declare.s GetSensorName(*Sensor)
    Declare.l GetSensorType(*Sensor)
    Declare.l GetSensorNonPortableType(*Sensor)
    Declare.b GetSensorData(*Sensor, *FloatData, NumValues.l)
    Declare   CloseSensor(*Sensor)
    Declare   UpdateSensors()
    ;}

    ;{ Joystick (SDL_joystick.h)
    Declare.b HasJoystick()
    Declare.i GetJoysticks(*OutCount)                  ; SDL_JoystickID *, FreeMem when done

    ; Properties by instance ID (no need to OpenJoystick first)
    Declare.s GetJoystickNameForID(InstanceID.l)
    Declare.s GetJoystickPathForID(InstanceID.l)
    Declare.l GetJoystickPlayerIndexForID(InstanceID.l)
    Declare   GetJoystickGUIDForID(InstanceID.l, *OutGUID.SDL_GUID)
    Declare.w GetJoystickVendorForID(InstanceID.l)
    Declare.w GetJoystickProductForID(InstanceID.l)
    Declare.w GetJoystickProductVersionForID(InstanceID.l)
    Declare.l GetJoystickTypeForID(InstanceID.l)

    ; Lifecycle / handles
    Declare.i OpenJoystick(InstanceID.l)               ; SDL_Joystick *
    Declare.i GetJoystickFromID(InstanceID.l)
    Declare.i GetJoystickFromPlayerIndex(PlayerIndex.l)
    Declare.l GetJoystickProperties(*Joystick)
    Declare.l GetJoystickID(*Joystick)
    Declare.s GetJoystickName(*Joystick)
    Declare.s GetJoystickPath(*Joystick)
    Declare.l GetJoystickPlayerIndex(*Joystick)
    Declare.b SetJoystickPlayerIndex(*Joystick, PlayerIndex.l)
    Declare   GetJoystickGUID(*Joystick, *OutGUID.SDL_GUID)
    Declare.w GetJoystickVendor(*Joystick)
    Declare.w GetJoystickProduct(*Joystick)
    Declare.w GetJoystickProductVersion(*Joystick)
    Declare.w GetJoystickFirmwareVersion(*Joystick)
    Declare.s GetJoystickSerial(*Joystick)
    Declare.l GetJoystickType(*Joystick)
    Declare.l GetJoystickConnectionState(*Joystick)
    Declare.l GetJoystickPowerInfo(*Joystick, *OutPercent)
    Declare.b JoystickConnected(*Joystick)
    Declare   CloseJoystick(*Joystick)

    ; State
    Declare.l GetNumJoystickAxes(*Joystick)
    Declare.l GetNumJoystickBalls(*Joystick)
    Declare.l GetNumJoystickButtons(*Joystick)
    Declare.l GetNumJoystickHats(*Joystick)
    Declare.w GetJoystickAxis(*Joystick, Axis.l)
    Declare.b GetJoystickAxisInitialState(*Joystick, Axis.l, *OutState)
    Declare.b GetJoystickBall(*Joystick, Ball.l, *OutDx, *OutDy)
    Declare.b GetJoystickButton(*Joystick, Button.l)
    Declare.b GetJoystickHat(*Joystick, Hat.l)

    ; Output
    Declare.b RumbleJoystick(*Joystick, LowFreq.w, HighFreq.w, DurationMS.l)
    Declare.b RumbleJoystickTriggers(*Joystick, Left.w, Right.w, DurationMS.l)
    Declare.b SetJoystickLED(*Joystick, R.b, G.b, B.b)
    Declare.b SendJoystickEffect(*Joystick, *Data, Size.l)

    ; Misc
    Declare   UpdateJoysticks()
    Declare   LockJoysticks()
    Declare   UnlockJoysticks()
    Declare.b TryLockJoysticks()
    Declare   SetJoystickEventsEnabled(Enabled.b)
    Declare.b JoystickEventsEnabled()

    ; Virtual joysticks
    Declare.l AttachVirtualJoystick(*Desc.SDL_VirtualJoystickDesc)
    Declare.b DetachVirtualJoystick(InstanceID.l)
    Declare.b IsJoystickVirtual(InstanceID.l)
    Declare.b SetJoystickVirtualAxis(*Joystick, Axis.l, Value.w)
    Declare.b SetJoystickVirtualBall(*Joystick, Ball.l, XRel.w, YRel.w)
    Declare.b SetJoystickVirtualButton(*Joystick, Button.l, Down.b)
    Declare.b SetJoystickVirtualHat(*Joystick, Hat.l, Value.b)
    Declare.b SetJoystickVirtualTouchpad(*Joystick, Touchpad.l, Finger.l, Down.b, X.f, Y.f, Pressure.f)
    Declare.b SendJoystickVirtualSensorData(*Joystick, SensorType.l, SensorTimestamp.q, *FloatData, NumValues.l)
    ;}

    ;{ Gamepad (SDL_gamepad.h - higher-level layer on top of Joystick)
    Declare.b HasGamepad()
    Declare.i GetGamepads(*OutCount)                ; SDL_JoystickID *, FreeMem when done
    Declare.b IsGamepad(InstanceID.l)
    Declare.s GetGamepadNameForID(InstanceID.l)
    Declare.s GetGamepadPathForID(InstanceID.l)
    Declare.l GetGamepadPlayerIndexForID(InstanceID.l)
    Declare   GetGamepadGUIDForID(InstanceID.l, *OutGUID.SDL_GUID)
    Declare.w GetGamepadVendorForID(InstanceID.l)
    Declare.w GetGamepadProductForID(InstanceID.l)
    Declare.w GetGamepadProductVersionForID(InstanceID.l)
    Declare.l GetGamepadTypeForID(InstanceID.l)
    Declare.l GetRealGamepadTypeForID(InstanceID.l)
    Declare.s GetGamepadMappingForID(InstanceID.l)   ; SDL-allocated, freed inside wrapper
    Declare.i OpenGamepad(InstanceID.l)              ; SDL_Gamepad *
    Declare.i GetGamepadFromID(InstanceID.l)
    Declare.i GetGamepadFromPlayerIndex(PlayerIndex.l)
    Declare.l GetGamepadProperties(*Gamepad)
    Declare.l GetGamepadID(*Gamepad)
    Declare.s GetGamepadName(*Gamepad)
    Declare.s GetGamepadPath(*Gamepad)
    Declare.l GetGamepadPlayerIndex(*Gamepad)
    Declare.b SetGamepadPlayerIndex(*Gamepad, PlayerIndex.l)
    Declare.w GetGamepadVendor(*Gamepad)
    Declare.w GetGamepadProduct(*Gamepad)
    Declare.w GetGamepadProductVersion(*Gamepad)
    Declare.w GetGamepadFirmwareVersion(*Gamepad)
    Declare.s GetGamepadSerial(*Gamepad)
    Declare.q GetGamepadSteamHandle(*Gamepad)
    Declare.l GetGamepadType(*Gamepad)
    Declare.l GetRealGamepadType(*Gamepad)
    Declare.l GetGamepadConnectionState(*Gamepad)
    Declare.l GetGamepadPowerInfo(*Gamepad, *OutPercent)
    Declare.b GamepadConnected(*Gamepad)
    Declare.i GetGamepadJoystick(*Gamepad)
    Declare.s GetGamepadMapping(*Gamepad)
    Declare.i GetGamepadBindings(*Gamepad, *OutCount)  ; SDL_GamepadBinding **, FreeMem the outer
    Declare   CloseGamepad(*Gamepad)

    ; State
    Declare.b GamepadHasAxis(*Gamepad, Axis.l)
    Declare.b GamepadHasButton(*Gamepad, Button.l)
    Declare.b GamepadHasCapSense(*Gamepad, CapSenseType.l)
    Declare.b GamepadHasSensor(*Gamepad, SensorType.l)
    Declare.w GetGamepadAxis(*Gamepad, Axis.l)
    Declare.b GetGamepadButton(*Gamepad, Button.l)
    Declare.l GetGamepadButtonLabel(*Gamepad, Button.l)
    Declare.l GetGamepadButtonLabelForType(GamepadType.l, Button.l)
    Declare.b GetGamepadCapSense(*Gamepad, CapSenseType.l)

    ; Touchpad
    Declare.l GetNumGamepadTouchpads(*Gamepad)
    Declare.l GetNumGamepadTouchpadFingers(*Gamepad, Touchpad.l)
    Declare.b GetGamepadTouchpadFinger(*Gamepad, Touchpad.l, Finger.l, *OutDown, *OutX, *OutY, *OutPressure)

    ; Sensor
    Declare.b SetGamepadSensorEnabled(*Gamepad, SensorType.l, Enabled.b)
    Declare.b GamepadSensorEnabled(*Gamepad, SensorType.l)
    Declare.b GetGamepadSensorData(*Gamepad, SensorType.l, *FloatData, NumValues.l)
    Declare.f GetGamepadSensorDataRate(*Gamepad, SensorType.l)

    ; String <-> enum
    Declare.s GetGamepadStringForAxis(Axis.l)
    Declare.s GetGamepadStringForButton(Button.l)
    Declare.s GetGamepadStringForType(GamepadType.l)
    Declare.l GetGamepadAxisFromString(S.s)
    Declare.l GetGamepadButtonFromString(S.s)
    Declare.l GetGamepadTypeFromString(S.s)
    Declare.s GetGamepadAppleSFSymbolsNameForAxis(*Gamepad, Axis.l)
    Declare.s GetGamepadAppleSFSymbolsNameForButton(*Gamepad, Button.l)

    ; Output
    Declare.b RumbleGamepad(*Gamepad, LowFreq.w, HighFreq.w, DurationMS.l)
    Declare.b RumbleGamepadTriggers(*Gamepad, Left.w, Right.w, DurationMS.l)
    Declare.b SetGamepadLED(*Gamepad, R.b, G.b, B.b)
    Declare.b SendGamepadEffect(*Gamepad, *Data, Size.l)

    ; Mapping admin
    Declare.l AddGamepadMapping(Mapping.s)
    Declare.l AddGamepadMappingsFromFile(File.s)
    Declare.l AddGamepadMappingsFromIO(*IOStream, CloseIO.b)
    Declare.b ReloadGamepadMappings()
    Declare.i GetGamepadMappings(*OutCount)          ; char ** - raw, see notes
    Declare.s GetGamepadMappingForGUID(*GUID.SDL_GUID)
    Declare.b SetGamepadMapping(InstanceID.l, Mapping.s)

    ; Misc
    Declare   UpdateGamepads()
    Declare   SetGamepadEventsEnabled(Enabled.b)
    Declare.b GamepadEventsEnabled()
    ;}

    ;{ Mouse (SDL_mouse.h)
    Declare.b HasMouse()
    Declare.i GetMice(*OutCount)                    ; returns SDL_MouseID *, caller must FreeMem it
    Declare.s GetMouseNameForID(InstanceID.l)
    Declare.i GetMouseFocus()                       ; returns SDL_Window *
    Declare.l GetMouseState(*OutX, *OutY)           ; out: float x, float y; return: SDL_MouseButtonFlags
    Declare.l GetGlobalMouseState(*OutX, *OutY)
    Declare.l GetRelativeMouseState(*OutX, *OutY)
    Declare   WarpMouseInWindow(*Window, X.f, Y.f)
    Declare.b WarpMouseGlobal(X.f, Y.f)
    Declare.b CaptureMouse(Enabled.b)
    Declare.b SetWindowRelativeMouseMode(*Window, Enabled.b)
    Declare.b GetWindowRelativeMouseMode(*Window)
    Declare.b SetWindowMouseGrab(*Window, Grabbed.b)
    Declare.b GetWindowMouseGrab(*Window)
    Declare.b SetWindowMouseRect(*Window, *Rect.SDL_Rect)
    Declare.i GetWindowMouseRect(*Window)           ; returns const SDL_Rect *
    Declare.i CreateCursor(*Data, *Mask, W.l, H.l, HotX.l, HotY.l)
    Declare.i CreateColorCursor(*Surface, HotX.l, HotY.l)
    Declare.i CreateAnimatedCursor(*Frames.SDL_CursorFrameInfo, FrameCount.l, HotX.l, HotY.l)
    Declare.i CreateSystemCursor(CursorID.l)
    Declare.b SetCursor(*Cursor)
    Declare.i GetCursor()
    Declare.i GetDefaultCursor()
    Declare   DestroyCursor(*Cursor)
    Declare.b ShowCursor()
    Declare.b HideCursor()
    Declare.b CursorVisible()
    Declare.b SetRelativeMouseTransform(*Callback, *UserData)
    ;}

    ;{ Events (SDL_events.h)
    Declare.b PollEvent(*Event.SDL_Event)
    Declare   PumpEvents()
    Declare.b WaitEvent(*Event.SDL_Event)
    Declare.b WaitEventTimeout(*Event.SDL_Event, TimeoutMS.l)
    Declare.b PushEvent(*Event.SDL_Event)
    Declare.l PeepEvents(*Events.SDL_Event, NumEvents.l, Action.l, MinType.l, MaxType.l)
    Declare.b HasEvent(EventType.l)
    Declare.b HasEvents(MinType.l, MaxType.l)
    Declare   FlushEvent(EventType.l)
    Declare   FlushEvents(MinType.l, MaxType.l)
    Declare.b EventEnabled(EventType.l)
    Declare   SetEventEnabled(EventType.l, Enabled.b)
    Declare.l RegisterEvents(NumEvents.l)
    Declare.b AddEventWatch(*Filter, *UserData)
    Declare   RemoveEventWatch(*Filter, *UserData)
    Declare   SetEventFilter(*Filter, *UserData)
    Declare.b GetEventFilter(*OutFilter, *OutUserData)
    Declare   FilterEvents(*Filter, *UserData)
    Declare.s GetEventDescription(*Event.SDL_Event)
    Declare.i GetWindowFromEvent(*Event.SDL_Event)
    ;}

    ;{ Assert (SDL_assert.h)
    Declare   SetAssertionHandler(*Handler, *UserData)
    Declare.i GetAssertionHandler(*OutUserData)
    Declare.i GetDefaultAssertionHandler()
    Declare.i GetAssertionReport()
    Declare   ResetAssertionReport()
    ; ReportAssertion: SDL stores the function/file pointers PERMANENTLY in the AssertData
    ; record. Pass UTF-8 cstr pointers that live until SDL_Quit() / ResetAssertionReport().
    ; Typically: a once-allocated buffer per assertion site. *Data must also outlive the call.
    Declare.l ReportAssertion(*Data.SDL_AssertData, *FunctionName, *FileName, LineNum.l)
    ;}

    ;{ Properties (SDL_properties.h - SDL_PropertiesID is Uint32, mapped to .l in PB)
    Declare.l CreateProperties()
    Declare   DestroyProperties(Props.l)
    Declare.b CopyProperties(SrcProps.l, DstProps.l)
    Declare.b LockProperties(Props.l)
    Declare   UnlockProperties(Props.l)
    Declare.l GetGlobalProperties()
    Declare.b HasProperty(Props.l, Name.s)
    Declare.l GetPropertyType(Props.l, Name.s)
    Declare.b ClearProperty(Props.l, Name.s)
    Declare.b EnumerateProperties(Props.l, *Callback, *UserData)
    Declare.b SetStringProperty(Props.l, Name.s, Value.s)
    Declare.s GetStringProperty(Props.l, Name.s, DefaultValue.s)
    Declare.b SetNumberProperty(Props.l, Name.s, Value.q)
    Declare.q GetNumberProperty(Props.l, Name.s, DefaultValue.q)
    Declare.b SetFloatProperty(Props.l, Name.s, Value.f)
    Declare.f GetFloatProperty(Props.l, Name.s, DefaultValue.f)
    Declare.b SetBooleanProperty(Props.l, Name.s, Value.b)
    Declare.b GetBooleanProperty(Props.l, Name.s, DefaultValue.b)
    Declare.b SetPointerProperty(Props.l, Name.s, *Value)
    Declare.i GetPointerProperty(Props.l, Name.s, *DefaultValue)
    Declare.b SetPointerPropertyWithCleanup(Props.l, Name.s, *Value, *Cleanup, *UserData)
    ;}

    ;{ Hints (SDL_hints.h)
    Declare.b SetHint(Name.s, Value.s)
    Declare.b SetHintWithPriority(Name.s, Value.s, Priority.l)
    Declare.s GetHint(Name.s)
    Declare.b GetHintBoolean(Name.s, DefaultValue.b)
    Declare.b ResetHint(Name.s)
    Declare   ResetHints()
    Declare.b AddHintCallback(Name.s, *Callback, *UserData)
    Declare   RemoveHintCallback(Name.s, *Callback, *UserData)
    ;}

    ;{ Error (SDL_error.h)
    Declare.s GetError()
    Declare.b SetError(Message.s)
    Declare.b ClearError()
    Declare.b OutOfMemory()
    Declare.b InvalidParamError(ParamName.s)
    Declare.b Unsupported()
    ;}

    ;{ Version (SDL_version.h)
    Declare.l GetVersion()
    Declare.s GetRevision()
    Declare.l VersionNum(Major.l, Minor.l, Micro.l)
    Declare.l VersionNumMajor(Version.l)
    Declare.l VersionNumMinor(Version.l)
    Declare.l VersionNumMicro(Version.l)
    Declare.b VersionAtLeast(Major.l, Minor.l, Micro.l)
    ;}

    ;{ Hint name constants (SDL_hints.h - keys for SetHint / GetHint)
    #SDL_HINT_ALLOW_ALT_TAB_WHILE_GRABBED = "SDL_ALLOW_ALT_TAB_WHILE_GRABBED"
    #SDL_HINT_ANDROID_ALLOW_PERSISTENT_FOLDER_ACCESS = "SDL_ANDROID_ALLOW_PERSISTENT_FOLDER_ACCESS"
    #SDL_HINT_ANDROID_ALLOW_RECREATE_ACTIVITY = "SDL_ANDROID_ALLOW_RECREATE_ACTIVITY"
    #SDL_HINT_ANDROID_BLOCK_ON_PAUSE = "SDL_ANDROID_BLOCK_ON_PAUSE"
    #SDL_HINT_ANDROID_LOW_LATENCY_AUDIO = "SDL_ANDROID_LOW_LATENCY_AUDIO"
    #SDL_HINT_ANDROID_TRAP_BACK_BUTTON = "SDL_ANDROID_TRAP_BACK_BUTTON"
    #SDL_HINT_APPLE_TV_CONTROLLER_UI_EVENTS = "SDL_APPLE_TV_CONTROLLER_UI_EVENTS"
    #SDL_HINT_APPLE_TV_REMOTE_ALLOW_ROTATION = "SDL_APPLE_TV_REMOTE_ALLOW_ROTATION"
    #SDL_HINT_APP_ID = "SDL_APP_ID"
    #SDL_HINT_APP_NAME = "SDL_APP_NAME"
    #SDL_HINT_ASSERT = "SDL_ASSERT"
    #SDL_HINT_AUDIO_ALSA_DEFAULT_DEVICE = "SDL_AUDIO_ALSA_DEFAULT_DEVICE"
    #SDL_HINT_AUDIO_ALSA_DEFAULT_PLAYBACK_DEVICE = "SDL_AUDIO_ALSA_DEFAULT_PLAYBACK_DEVICE"
    #SDL_HINT_AUDIO_ALSA_DEFAULT_RECORDING_DEVICE = "SDL_AUDIO_ALSA_DEFAULT_RECORDING_DEVICE"
    #SDL_HINT_AUDIO_CATEGORY = "SDL_AUDIO_CATEGORY"
    #SDL_HINT_AUDIO_CHANNELS = "SDL_AUDIO_CHANNELS"
    #SDL_HINT_AUDIO_DEVICE_APP_ICON_NAME = "SDL_AUDIO_DEVICE_APP_ICON_NAME"
    #SDL_HINT_AUDIO_DEVICE_RAW_STREAM = "SDL_AUDIO_DEVICE_RAW_STREAM"
    #SDL_HINT_AUDIO_DEVICE_SAMPLE_FRAMES = "SDL_AUDIO_DEVICE_SAMPLE_FRAMES"
    #SDL_HINT_AUDIO_DEVICE_STREAM_NAME = "SDL_AUDIO_DEVICE_STREAM_NAME"
    #SDL_HINT_AUDIO_DEVICE_STREAM_ROLE = "SDL_AUDIO_DEVICE_STREAM_ROLE"
    #SDL_HINT_AUDIO_DISK_INPUT_FILE = "SDL_AUDIO_DISK_INPUT_FILE"
    #SDL_HINT_AUDIO_DISK_OUTPUT_FILE = "SDL_AUDIO_DISK_OUTPUT_FILE"
    #SDL_HINT_AUDIO_DISK_TIMESCALE = "SDL_AUDIO_DISK_TIMESCALE"
    #SDL_HINT_AUDIO_DRIVER = "SDL_AUDIO_DRIVER"
    #SDL_HINT_AUDIO_DUCK_OTHERS = "SDL_AUDIO_DUCK_OTHERS"
    #SDL_HINT_AUDIO_DUMMY_TIMESCALE = "SDL_AUDIO_DUMMY_TIMESCALE"
    #SDL_HINT_AUDIO_FORMAT = "SDL_AUDIO_FORMAT"
    #SDL_HINT_AUDIO_FREQUENCY = "SDL_AUDIO_FREQUENCY"
    #SDL_HINT_AUDIO_INCLUDE_MONITORS = "SDL_AUDIO_INCLUDE_MONITORS"
    #SDL_HINT_AUTO_UPDATE_JOYSTICKS = "SDL_AUTO_UPDATE_JOYSTICKS"
    #SDL_HINT_AUTO_UPDATE_SENSORS = "SDL_AUTO_UPDATE_SENSORS"
    #SDL_HINT_BMP_SAVE_LEGACY_FORMAT = "SDL_BMP_SAVE_LEGACY_FORMAT"
    #SDL_HINT_CAMERA_DRIVER = "SDL_CAMERA_DRIVER"
    #SDL_HINT_CPU_FEATURE_MASK = "SDL_CPU_FEATURE_MASK"
    #SDL_HINT_DISPLAY_USABLE_BOUNDS = "SDL_DISPLAY_USABLE_BOUNDS"
    #SDL_HINT_DOS_ALLOW_DIRECT_FRAMEBUFFER = "SDL_DOS_ALLOW_DIRECT_FRAMEBUFFER"
    #SDL_HINT_EGL_LIBRARY = "SDL_EGL_LIBRARY"
    #SDL_HINT_EMSCRIPTEN_ASYNCIFY = "SDL_EMSCRIPTEN_ASYNCIFY"
    #SDL_HINT_EMSCRIPTEN_CANVAS_SELECTOR = "SDL_EMSCRIPTEN_CANVAS_SELECTOR"
    #SDL_HINT_EMSCRIPTEN_KEYBOARD_ELEMENT = "SDL_EMSCRIPTEN_KEYBOARD_ELEMENT"
    #SDL_HINT_ENABLE_SCREEN_KEYBOARD = "SDL_ENABLE_SCREEN_KEYBOARD"
    #SDL_HINT_EVDEV_DEVICES = "SDL_EVDEV_DEVICES"
    #SDL_HINT_EVENT_LOGGING = "SDL_EVENT_LOGGING"
    #SDL_HINT_FILE_DIALOG_DRIVER = "SDL_FILE_DIALOG_DRIVER"
    #SDL_HINT_FORCE_RAISEWINDOW = "SDL_FORCE_RAISEWINDOW"
    #SDL_HINT_FRAMEBUFFER_ACCELERATION = "SDL_FRAMEBUFFER_ACCELERATION"
    #SDL_HINT_GAMECONTROLLERCONFIG = "SDL_GAMECONTROLLERCONFIG"
    #SDL_HINT_GAMECONTROLLERCONFIG_FILE = "SDL_GAMECONTROLLERCONFIG_FILE"
    #SDL_HINT_GAMECONTROLLERTYPE = "SDL_GAMECONTROLLERTYPE"
    #SDL_HINT_GAMECONTROLLER_IGNORE_DEVICES = "SDL_GAMECONTROLLER_IGNORE_DEVICES"
    #SDL_HINT_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT = "SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT"
    #SDL_HINT_GAMECONTROLLER_SENSOR_FUSION = "SDL_GAMECONTROLLER_SENSOR_FUSION"
    #SDL_HINT_GDK_TEXTINPUT_DEFAULT_TEXT = "SDL_GDK_TEXTINPUT_DEFAULT_TEXT"
    #SDL_HINT_GDK_TEXTINPUT_DESCRIPTION = "SDL_GDK_TEXTINPUT_DESCRIPTION"
    #SDL_HINT_GDK_TEXTINPUT_MAX_LENGTH = "SDL_GDK_TEXTINPUT_MAX_LENGTH"
    #SDL_HINT_GDK_TEXTINPUT_SCOPE = "SDL_GDK_TEXTINPUT_SCOPE"
    #SDL_HINT_GDK_TEXTINPUT_TITLE = "SDL_GDK_TEXTINPUT_TITLE"
    #SDL_HINT_GPU_DRIVER = "SDL_GPU_DRIVER"
    #SDL_HINT_HIDAPI_ENUMERATE_ONLY_CONTROLLERS = "SDL_HIDAPI_ENUMERATE_ONLY_CONTROLLERS"
    #SDL_HINT_HIDAPI_IGNORE_DEVICES = "SDL_HIDAPI_IGNORE_DEVICES"
    #SDL_HINT_HIDAPI_LIBUSB = "SDL_HIDAPI_LIBUSB"
    #SDL_HINT_HIDAPI_LIBUSB_GAMECUBE = "SDL_HIDAPI_LIBUSB_GAMECUBE"
    #SDL_HINT_HIDAPI_LIBUSB_WHITELIST = "SDL_HIDAPI_LIBUSB_WHITELIST"
    #SDL_HINT_HIDAPI_UDEV = "SDL_HIDAPI_UDEV"
    #SDL_HINT_IME_IMPLEMENTED_UI = "SDL_IME_IMPLEMENTED_UI"
    #SDL_HINT_INVALID_PARAM_CHECKS = "SDL_INVALID_PARAM_CHECKS"
    #SDL_HINT_IOS_HIDE_HOME_INDICATOR = "SDL_IOS_HIDE_HOME_INDICATOR"
    #SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS = "SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS"
    #SDL_HINT_JOYSTICK_ARCADESTICK_DEVICES = "SDL_JOYSTICK_ARCADESTICK_DEVICES"
    #SDL_HINT_JOYSTICK_ARCADESTICK_DEVICES_EXCLUDED = "SDL_JOYSTICK_ARCADESTICK_DEVICES_EXCLUDED"
    #SDL_HINT_JOYSTICK_BLACKLIST_DEVICES = "SDL_JOYSTICK_BLACKLIST_DEVICES"
    #SDL_HINT_JOYSTICK_BLACKLIST_DEVICES_EXCLUDED = "SDL_JOYSTICK_BLACKLIST_DEVICES_EXCLUDED"
    #SDL_HINT_JOYSTICK_DEVICE = "SDL_JOYSTICK_DEVICE"
    #SDL_HINT_JOYSTICK_DIRECTINPUT = "SDL_JOYSTICK_DIRECTINPUT"
    #SDL_HINT_JOYSTICK_DRUM_DEVICES = "SDL_JOYSTICK_DRUM_DEVICES"
    #SDL_HINT_JOYSTICK_ENHANCED_REPORTS = "SDL_JOYSTICK_ENHANCED_REPORTS"
    #SDL_HINT_JOYSTICK_FLIGHTSTICK_DEVICES = "SDL_JOYSTICK_FLIGHTSTICK_DEVICES"
    #SDL_HINT_JOYSTICK_FLIGHTSTICK_DEVICES_EXCLUDED = "SDL_JOYSTICK_FLIGHTSTICK_DEVICES_EXCLUDED"
    #SDL_HINT_JOYSTICK_GAMECUBE_DEVICES = "SDL_JOYSTICK_GAMECUBE_DEVICES"
    #SDL_HINT_JOYSTICK_GAMECUBE_DEVICES_EXCLUDED = "SDL_JOYSTICK_GAMECUBE_DEVICES_EXCLUDED"
    #SDL_HINT_JOYSTICK_GAMEINPUT = "SDL_JOYSTICK_GAMEINPUT"
    #SDL_HINT_JOYSTICK_GAMEINPUT_RAW = "SDL_JOYSTICK_GAMEINPUT_RAW"
    #SDL_HINT_JOYSTICK_GUITAR_DEVICES = "SDL_JOYSTICK_GUITAR_DEVICES"
    #SDL_HINT_JOYSTICK_HAPTIC_AXES = "SDL_JOYSTICK_HAPTIC_AXES"
    #SDL_HINT_JOYSTICK_HIDAPI = "SDL_JOYSTICK_HIDAPI"
    #SDL_HINT_JOYSTICK_HIDAPI_8BITDO = "SDL_JOYSTICK_HIDAPI_8BITDO"
    #SDL_HINT_JOYSTICK_HIDAPI_COMBINE_JOY_CONS = "SDL_JOYSTICK_HIDAPI_COMBINE_JOY_CONS"
    #SDL_HINT_JOYSTICK_HIDAPI_FLYDIGI = "SDL_JOYSTICK_HIDAPI_FLYDIGI"
    #SDL_HINT_JOYSTICK_HIDAPI_GAMECUBE = "SDL_JOYSTICK_HIDAPI_GAMECUBE"
    #SDL_HINT_JOYSTICK_HIDAPI_GAMECUBE_RUMBLE_BRAKE = "SDL_JOYSTICK_HIDAPI_GAMECUBE_RUMBLE_BRAKE"
    #SDL_HINT_JOYSTICK_HIDAPI_GAMESIR = "SDL_JOYSTICK_HIDAPI_GAMESIR"
    #SDL_HINT_JOYSTICK_HIDAPI_GIP = "SDL_JOYSTICK_HIDAPI_GIP"
    #SDL_HINT_JOYSTICK_HIDAPI_GIP_RESET_FOR_METADATA = "SDL_JOYSTICK_HIDAPI_GIP_RESET_FOR_METADATA"
    #SDL_HINT_JOYSTICK_HIDAPI_JOYCON_HOME_LED = "SDL_JOYSTICK_HIDAPI_JOYCON_HOME_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_JOY_CONS = "SDL_JOYSTICK_HIDAPI_JOY_CONS"
    #SDL_HINT_JOYSTICK_HIDAPI_LG4FF = "SDL_JOYSTICK_HIDAPI_LG4FF"
    #SDL_HINT_JOYSTICK_HIDAPI_LUNA = "SDL_JOYSTICK_HIDAPI_LUNA"
    #SDL_HINT_JOYSTICK_HIDAPI_NINTENDO_CLASSIC = "SDL_JOYSTICK_HIDAPI_NINTENDO_CLASSIC"
    #SDL_HINT_JOYSTICK_HIDAPI_PS3 = "SDL_JOYSTICK_HIDAPI_PS3"
    #SDL_HINT_JOYSTICK_HIDAPI_PS3_SIXAXIS_DRIVER = "SDL_JOYSTICK_HIDAPI_PS3_SIXAXIS_DRIVER"
    #SDL_HINT_JOYSTICK_HIDAPI_PS4 = "SDL_JOYSTICK_HIDAPI_PS4"
    #SDL_HINT_JOYSTICK_HIDAPI_PS4_REPORT_INTERVAL = "SDL_JOYSTICK_HIDAPI_PS4_REPORT_INTERVAL"
    #SDL_HINT_JOYSTICK_HIDAPI_PS5 = "SDL_JOYSTICK_HIDAPI_PS5"
    #SDL_HINT_JOYSTICK_HIDAPI_PS5_PLAYER_LED = "SDL_JOYSTICK_HIDAPI_PS5_PLAYER_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_SHIELD = "SDL_JOYSTICK_HIDAPI_SHIELD"
    #SDL_HINT_JOYSTICK_HIDAPI_SINPUT = "SDL_JOYSTICK_HIDAPI_SINPUT"
    #SDL_HINT_JOYSTICK_HIDAPI_STADIA = "SDL_JOYSTICK_HIDAPI_STADIA"
    #SDL_HINT_JOYSTICK_HIDAPI_STEAM = "SDL_JOYSTICK_HIDAPI_STEAM"
    #SDL_HINT_JOYSTICK_HIDAPI_STEAMDECK = "SDL_JOYSTICK_HIDAPI_STEAMDECK"
    #SDL_HINT_JOYSTICK_HIDAPI_STEAM_HOME_LED = "SDL_JOYSTICK_HIDAPI_STEAM_HOME_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_STEAM_HORI = "SDL_JOYSTICK_HIDAPI_STEAM_HORI"
    #SDL_HINT_JOYSTICK_HIDAPI_SWITCH = "SDL_JOYSTICK_HIDAPI_SWITCH"
    #SDL_HINT_JOYSTICK_HIDAPI_SWITCH2 = "SDL_JOYSTICK_HIDAPI_SWITCH2"
    #SDL_HINT_JOYSTICK_HIDAPI_SWITCH_HOME_LED = "SDL_JOYSTICK_HIDAPI_SWITCH_HOME_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_SWITCH_PLAYER_LED = "SDL_JOYSTICK_HIDAPI_SWITCH_PLAYER_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_VERTICAL_JOY_CONS = "SDL_JOYSTICK_HIDAPI_VERTICAL_JOY_CONS"
    #SDL_HINT_JOYSTICK_HIDAPI_WII = "SDL_JOYSTICK_HIDAPI_WII"
    #SDL_HINT_JOYSTICK_HIDAPI_WII_PLAYER_LED = "SDL_JOYSTICK_HIDAPI_WII_PLAYER_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_XBOX = "SDL_JOYSTICK_HIDAPI_XBOX"
    #SDL_HINT_JOYSTICK_HIDAPI_XBOX_360 = "SDL_JOYSTICK_HIDAPI_XBOX_360"
    #SDL_HINT_JOYSTICK_HIDAPI_XBOX_360_PLAYER_LED = "SDL_JOYSTICK_HIDAPI_XBOX_360_PLAYER_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_XBOX_360_WIRELESS = "SDL_JOYSTICK_HIDAPI_XBOX_360_WIRELESS"
    #SDL_HINT_JOYSTICK_HIDAPI_XBOX_ONE = "SDL_JOYSTICK_HIDAPI_XBOX_ONE"
    #SDL_HINT_JOYSTICK_HIDAPI_XBOX_ONE_HOME_LED = "SDL_JOYSTICK_HIDAPI_XBOX_ONE_HOME_LED"
    #SDL_HINT_JOYSTICK_HIDAPI_ZUIKI = "SDL_JOYSTICK_HIDAPI_ZUIKI"
    #SDL_HINT_JOYSTICK_IOKIT = "SDL_JOYSTICK_IOKIT"
    #SDL_HINT_JOYSTICK_LINUX_CLASSIC = "SDL_JOYSTICK_LINUX_CLASSIC"
    #SDL_HINT_JOYSTICK_LINUX_DEADZONES = "SDL_JOYSTICK_LINUX_DEADZONES"
    #SDL_HINT_JOYSTICK_LINUX_DIGITAL_HATS = "SDL_JOYSTICK_LINUX_DIGITAL_HATS"
    #SDL_HINT_JOYSTICK_LINUX_HAT_DEADZONES = "SDL_JOYSTICK_LINUX_HAT_DEADZONES"
    #SDL_HINT_JOYSTICK_MFI = "SDL_JOYSTICK_MFI"
    #SDL_HINT_JOYSTICK_RAWINPUT = "SDL_JOYSTICK_RAWINPUT"
    #SDL_HINT_JOYSTICK_RAWINPUT_CORRELATE_XINPUT = "SDL_JOYSTICK_RAWINPUT_CORRELATE_XINPUT"
    #SDL_HINT_JOYSTICK_ROG_CHAKRAM = "SDL_JOYSTICK_ROG_CHAKRAM"
    #SDL_HINT_JOYSTICK_THREAD = "SDL_JOYSTICK_THREAD"
    #SDL_HINT_JOYSTICK_THROTTLE_DEVICES = "SDL_JOYSTICK_THROTTLE_DEVICES"
    #SDL_HINT_JOYSTICK_THROTTLE_DEVICES_EXCLUDED = "SDL_JOYSTICK_THROTTLE_DEVICES_EXCLUDED"
    #SDL_HINT_JOYSTICK_WGI = "SDL_JOYSTICK_WGI"
    #SDL_HINT_JOYSTICK_WHEEL_DEVICES = "SDL_JOYSTICK_WHEEL_DEVICES"
    #SDL_HINT_JOYSTICK_WHEEL_DEVICES_EXCLUDED = "SDL_JOYSTICK_WHEEL_DEVICES_EXCLUDED"
    #SDL_HINT_JOYSTICK_ZERO_CENTERED_DEVICES = "SDL_JOYSTICK_ZERO_CENTERED_DEVICES"
    #SDL_HINT_KEYCODE_OPTIONS = "SDL_KEYCODE_OPTIONS"
    #SDL_HINT_KMSDRM_ATOMIC = "SDL_KMSDRM_ATOMIC"
    #SDL_HINT_KMSDRM_DEVICE_INDEX = "SDL_KMSDRM_DEVICE_INDEX"
    #SDL_HINT_KMSDRM_REQUIRE_DRM_MASTER = "SDL_KMSDRM_REQUIRE_DRM_MASTER"
    #SDL_HINT_LOGGING = "SDL_LOGGING"
    #SDL_HINT_MAC_BACKGROUND_APP = "SDL_MAC_BACKGROUND_APP"
    #SDL_HINT_MAC_CTRL_CLICK_EMULATE_RIGHT_CLICK = "SDL_MAC_CTRL_CLICK_EMULATE_RIGHT_CLICK"
    #SDL_HINT_MAC_OPENGL_ASYNC_DISPATCH = "SDL_MAC_OPENGL_ASYNC_DISPATCH"
    #SDL_HINT_MAC_OPTION_AS_ALT = "SDL_MAC_OPTION_AS_ALT"
    #SDL_HINT_MAC_PRESS_AND_HOLD = "SDL_MAC_PRESS_AND_HOLD"
    #SDL_HINT_MAC_SCROLL_MOMENTUM = "SDL_MAC_SCROLL_MOMENTUM"
    #SDL_HINT_MAIN_CALLBACK_RATE = "SDL_MAIN_CALLBACK_RATE"
    #SDL_HINT_MOUSE_AUTO_CAPTURE = "SDL_MOUSE_AUTO_CAPTURE"
    #SDL_HINT_MOUSE_DEFAULT_SYSTEM_CURSOR = "SDL_MOUSE_DEFAULT_SYSTEM_CURSOR"
    #SDL_HINT_MOUSE_DOUBLE_CLICK_RADIUS = "SDL_MOUSE_DOUBLE_CLICK_RADIUS"
    #SDL_HINT_MOUSE_DOUBLE_CLICK_TIME = "SDL_MOUSE_DOUBLE_CLICK_TIME"
    #SDL_HINT_MOUSE_DPI_SCALE_CURSORS = "SDL_MOUSE_DPI_SCALE_CURSORS"
    #SDL_HINT_MOUSE_EMULATE_WARP_WITH_RELATIVE = "SDL_MOUSE_EMULATE_WARP_WITH_RELATIVE"
    #SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH = "SDL_MOUSE_FOCUS_CLICKTHROUGH"
    #SDL_HINT_MOUSE_NORMAL_SPEED_SCALE = "SDL_MOUSE_NORMAL_SPEED_SCALE"
    #SDL_HINT_MOUSE_RELATIVE_CURSOR_VISIBLE = "SDL_MOUSE_RELATIVE_CURSOR_VISIBLE"
    #SDL_HINT_MOUSE_RELATIVE_MODE_CENTER = "SDL_MOUSE_RELATIVE_MODE_CENTER"
    #SDL_HINT_MOUSE_RELATIVE_SPEED_SCALE = "SDL_MOUSE_RELATIVE_SPEED_SCALE"
    #SDL_HINT_MOUSE_RELATIVE_SYSTEM_SCALE = "SDL_MOUSE_RELATIVE_SYSTEM_SCALE"
    #SDL_HINT_MOUSE_RELATIVE_WARP_MOTION = "SDL_MOUSE_RELATIVE_WARP_MOTION"
    #SDL_HINT_MOUSE_TOUCH_EVENTS = "SDL_MOUSE_TOUCH_EVENTS"
    #SDL_HINT_MUTE_CONSOLE_KEYBOARD = "SDL_MUTE_CONSOLE_KEYBOARD"
    #SDL_HINT_NO_SIGNAL_HANDLERS = "SDL_NO_SIGNAL_HANDLERS"
    #SDL_HINT_OPENGL_ES_DRIVER = "SDL_OPENGL_ES_DRIVER"
    #SDL_HINT_OPENGL_FORCE_SRGB_CAPABLE = "SDL_OPENGL_FORCE_SRGB_CAPABLE"
    #SDL_HINT_OPENGL_FORCE_SRGB_FRAMEBUFFER = "SDL_OPENGL_FORCE_SRGB_FRAMEBUFFER"
    #SDL_HINT_OPENGL_LIBRARY = "SDL_OPENGL_LIBRARY"
    #SDL_HINT_OPENXR_LIBRARY = "SDL_OPENXR_LIBRARY"
    #SDL_HINT_ORIENTATIONS = "SDL_ORIENTATIONS"
    #SDL_HINT_PEN_MOUSE_EVENTS = "SDL_PEN_MOUSE_EVENTS"
    #SDL_HINT_PEN_TOUCH_EVENTS = "SDL_PEN_TOUCH_EVENTS"
    #SDL_HINT_POLL_SENTINEL = "SDL_POLL_SENTINEL"
    #SDL_HINT_PREFERRED_LOCALES = "SDL_PREFERRED_LOCALES"
    #SDL_HINT_QUIT_ON_LAST_WINDOW_CLOSE = "SDL_QUIT_ON_LAST_WINDOW_CLOSE"
    #SDL_HINT_RENDER_DIRECT3D11_DEBUG = "SDL_RENDER_DIRECT3D11_DEBUG"
    #SDL_HINT_RENDER_DIRECT3D11_WARP = "SDL_RENDER_DIRECT3D11_WARP"
    #SDL_HINT_RENDER_DIRECT3D_THREADSAFE = "SDL_RENDER_DIRECT3D_THREADSAFE"
    #SDL_HINT_RENDER_DRIVER = "SDL_RENDER_DRIVER"
    #SDL_HINT_RENDER_GPU_DEBUG = "SDL_RENDER_GPU_DEBUG"
    #SDL_HINT_RENDER_GPU_LOW_POWER = "SDL_RENDER_GPU_LOW_POWER"
    #SDL_HINT_RENDER_LINE_METHOD = "SDL_RENDER_LINE_METHOD"
    #SDL_HINT_RENDER_METAL_PREFER_LOW_POWER_DEVICE = "SDL_RENDER_METAL_PREFER_LOW_POWER_DEVICE"
    #SDL_HINT_RENDER_VSYNC = "SDL_RENDER_VSYNC"
    #SDL_HINT_RENDER_VULKAN_DEBUG = "SDL_RENDER_VULKAN_DEBUG"
    #SDL_HINT_RETURN_KEY_HIDES_IME = "SDL_RETURN_KEY_HIDES_IME"
    #SDL_HINT_ROG_GAMEPAD_MICE = "SDL_ROG_GAMEPAD_MICE"
    #SDL_HINT_ROG_GAMEPAD_MICE_EXCLUDED = "SDL_ROG_GAMEPAD_MICE_EXCLUDED"
    #SDL_HINT_RPI_VIDEO_LAYER = "SDL_RPI_VIDEO_LAYER"
    #SDL_HINT_SCREENSAVER_INHIBIT_ACTIVITY_NAME = "SDL_SCREENSAVER_INHIBIT_ACTIVITY_NAME"
    #SDL_HINT_SHUTDOWN_DBUS_ON_QUIT = "SDL_SHUTDOWN_DBUS_ON_QUIT"
    #SDL_HINT_STORAGE_TITLE_DRIVER = "SDL_STORAGE_TITLE_DRIVER"
    #SDL_HINT_STORAGE_USER_DRIVER = "SDL_STORAGE_USER_DRIVER"
    #SDL_HINT_THREAD_FORCE_REALTIME_TIME_CRITICAL = "SDL_THREAD_FORCE_REALTIME_TIME_CRITICAL"
    #SDL_HINT_THREAD_PRIORITY_POLICY = "SDL_THREAD_PRIORITY_POLICY"
    #SDL_HINT_TIMER_RESOLUTION = "SDL_TIMER_RESOLUTION"
    #SDL_HINT_TOUCH_MOUSE_EVENTS = "SDL_TOUCH_MOUSE_EVENTS"
    #SDL_HINT_TRACKPAD_IS_TOUCH_ONLY = "SDL_TRACKPAD_IS_TOUCH_ONLY"
    #SDL_HINT_TV_REMOTE_AS_JOYSTICK = "SDL_TV_REMOTE_AS_JOYSTICK"
    #SDL_HINT_VIDEO_ALLOW_SCREENSAVER = "SDL_VIDEO_ALLOW_SCREENSAVER"
    #SDL_HINT_VIDEO_DISPLAY_PRIORITY = "SDL_VIDEO_DISPLAY_PRIORITY"
    #SDL_HINT_VIDEO_DOUBLE_BUFFER = "SDL_VIDEO_DOUBLE_BUFFER"
    #SDL_HINT_VIDEO_DRIVER = "SDL_VIDEO_DRIVER"
    #SDL_HINT_VIDEO_DUMMY_SAVE_FRAMES = "SDL_VIDEO_DUMMY_SAVE_FRAMES"
    #SDL_HINT_VIDEO_EGL_ALLOW_GETDISPLAY_FALLBACK = "SDL_VIDEO_EGL_ALLOW_GETDISPLAY_FALLBACK"
    #SDL_HINT_VIDEO_FORCE_EGL = "SDL_VIDEO_FORCE_EGL"
    #SDL_HINT_VIDEO_MAC_FULLSCREEN_MENU_VISIBILITY = "SDL_VIDEO_MAC_FULLSCREEN_MENU_VISIBILITY"
    #SDL_HINT_VIDEO_MAC_FULLSCREEN_SPACES = "SDL_VIDEO_MAC_FULLSCREEN_SPACES"
    #SDL_HINT_VIDEO_MATCH_EXCLUSIVE_MODE_ON_MOVE = "SDL_VIDEO_MATCH_EXCLUSIVE_MODE_ON_MOVE"
    #SDL_HINT_VIDEO_METAL_AUTO_RESIZE_DRAWABLE = "SDL_VIDEO_METAL_AUTO_RESIZE_DRAWABLE"
    #SDL_HINT_VIDEO_MINIMIZE_ON_FOCUS_LOSS = "SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS"
    #SDL_HINT_VIDEO_OFFSCREEN_SAVE_FRAMES = "SDL_VIDEO_OFFSCREEN_SAVE_FRAMES"
    #SDL_HINT_VIDEO_SYNC_WINDOW_OPERATIONS = "SDL_VIDEO_SYNC_WINDOW_OPERATIONS"
    #SDL_HINT_VIDEO_WAYLAND_ALLOW_LIBDECOR = "SDL_VIDEO_WAYLAND_ALLOW_LIBDECOR"
    #SDL_HINT_VIDEO_WAYLAND_MODE_EMULATION = "SDL_VIDEO_WAYLAND_MODE_EMULATION"
    #SDL_HINT_VIDEO_WAYLAND_MODE_SCALING = "SDL_VIDEO_WAYLAND_MODE_SCALING"
    #SDL_HINT_VIDEO_WAYLAND_PREFER_LIBDECOR = "SDL_VIDEO_WAYLAND_PREFER_LIBDECOR"
    #SDL_HINT_VIDEO_WAYLAND_SCALE_TO_DISPLAY = "SDL_VIDEO_WAYLAND_SCALE_TO_DISPLAY"
    #SDL_HINT_VIDEO_WIN_D3DCOMPILER = "SDL_VIDEO_WIN_D3DCOMPILER"
    #SDL_HINT_VIDEO_X11_ENABLE_XSYNC_EXT = "SDL_VIDEO_X11_ENABLE_XSYNC_EXT"
    #SDL_HINT_VIDEO_X11_EXTERNAL_WINDOW_INPUT = "SDL_VIDEO_X11_EXTERNAL_WINDOW_INPUT"
    #SDL_HINT_VIDEO_X11_NET_WM_BYPASS_COMPOSITOR = "SDL_VIDEO_X11_NET_WM_BYPASS_COMPOSITOR"
    #SDL_HINT_VIDEO_X11_NET_WM_PING = "SDL_VIDEO_X11_NET_WM_PING"
    #SDL_HINT_VIDEO_X11_NODIRECTCOLOR = "SDL_VIDEO_X11_NODIRECTCOLOR"
    #SDL_HINT_VIDEO_X11_SCALING_FACTOR = "SDL_VIDEO_X11_SCALING_FACTOR"
    #SDL_HINT_VIDEO_X11_VISUALID = "SDL_VIDEO_X11_VISUALID"
    #SDL_HINT_VIDEO_X11_WINDOW_VISUALID = "SDL_VIDEO_X11_WINDOW_VISUALID"
    #SDL_HINT_VIDEO_X11_XRANDR = "SDL_VIDEO_X11_XRANDR"
    #SDL_HINT_VITA_ENABLE_BACK_TOUCH = "SDL_VITA_ENABLE_BACK_TOUCH"
    #SDL_HINT_VITA_ENABLE_FRONT_TOUCH = "SDL_VITA_ENABLE_FRONT_TOUCH"
    #SDL_HINT_VITA_MODULE_PATH = "SDL_VITA_MODULE_PATH"
    #SDL_HINT_VITA_PVR_INIT = "SDL_VITA_PVR_INIT"
    #SDL_HINT_VITA_PVR_OPENGL = "SDL_VITA_PVR_OPENGL"
    #SDL_HINT_VITA_RESOLUTION = "SDL_VITA_RESOLUTION"
    #SDL_HINT_VITA_TOUCH_MOUSE_DEVICE = "SDL_VITA_TOUCH_MOUSE_DEVICE"
    #SDL_HINT_VULKAN_DISPLAY = "SDL_VULKAN_DISPLAY"
    #SDL_HINT_VULKAN_LIBRARY = "SDL_VULKAN_LIBRARY"
    #SDL_HINT_WAVE_CHUNK_LIMIT = "SDL_WAVE_CHUNK_LIMIT"
    #SDL_HINT_WAVE_FACT_CHUNK = "SDL_WAVE_FACT_CHUNK"
    #SDL_HINT_WAVE_RIFF_CHUNK_SIZE = "SDL_WAVE_RIFF_CHUNK_SIZE"
    #SDL_HINT_WAVE_TRUNCATION = "SDL_WAVE_TRUNCATION"
    #SDL_HINT_WINDOWS_CLOSE_ON_ALT_F4 = "SDL_WINDOWS_CLOSE_ON_ALT_F4"
    #SDL_HINT_WINDOWS_ENABLE_MENU_MNEMONICS = "SDL_WINDOWS_ENABLE_MENU_MNEMONICS"
    #SDL_HINT_WINDOWS_ENABLE_MESSAGELOOP = "SDL_WINDOWS_ENABLE_MESSAGELOOP"
    #SDL_HINT_WINDOWS_ERASE_BACKGROUND_MODE = "SDL_WINDOWS_ERASE_BACKGROUND_MODE"
    #SDL_HINT_WINDOWS_FORCE_SEMAPHORE_KERNEL = "SDL_WINDOWS_FORCE_SEMAPHORE_KERNEL"
    #SDL_HINT_WINDOWS_GAMEINPUT = "SDL_WINDOWS_GAMEINPUT"
    #SDL_HINT_WINDOWS_INTRESOURCE_ICON = "SDL_WINDOWS_INTRESOURCE_ICON"
    #SDL_HINT_WINDOWS_INTRESOURCE_ICON_SMALL = "SDL_WINDOWS_INTRESOURCE_ICON_SMALL"
    #SDL_HINT_WINDOWS_RAW_KEYBOARD = "SDL_WINDOWS_RAW_KEYBOARD"
    #SDL_HINT_WINDOWS_RAW_KEYBOARD_EXCLUDE_HOTKEYS = "SDL_WINDOWS_RAW_KEYBOARD_EXCLUDE_HOTKEYS"
    #SDL_HINT_WINDOWS_RAW_KEYBOARD_INPUTSINK = "SDL_WINDOWS_RAW_KEYBOARD_INPUTSINK"
    #SDL_HINT_WINDOWS_USE_D3D9EX = "SDL_WINDOWS_USE_D3D9EX"
    #SDL_HINT_WINDOW_ACTIVATE_WHEN_RAISED = "SDL_WINDOW_ACTIVATE_WHEN_RAISED"
    #SDL_HINT_WINDOW_ACTIVATE_WHEN_SHOWN = "SDL_WINDOW_ACTIVATE_WHEN_SHOWN"
    #SDL_HINT_WINDOW_ALLOW_TOPMOST = "SDL_WINDOW_ALLOW_TOPMOST"
    #SDL_HINT_WINDOW_FRAME_USABLE_WHILE_CURSOR_HIDDEN = "SDL_WINDOW_FRAME_USABLE_WHILE_CURSOR_HIDDEN"
    #SDL_HINT_X11_FORCE_OVERRIDE_REDIRECT = "SDL_X11_FORCE_OVERRIDE_REDIRECT"
    #SDL_HINT_X11_WINDOW_TYPE = "SDL_X11_WINDOW_TYPE"
    #SDL_HINT_X11_XCB_LIBRARY = "SDL_X11_XCB_LIBRARY"
    #SDL_HINT_XINPUT_ENABLED = "SDL_XINPUT_ENABLED"
    ;}
EndDeclareModule


Module SDL3
    EnableExplicit

    CompilerIf #PB_Compiler_32Bit
        CompilerError "Pure_SDL3 is 64-bit only"
    CompilerEndIf

    ;{ Private state
    Global Library.i = 0
    ;}

    ;{ Prototypes  -  PrototypeC for SDLCALL (cdecl). Bool returns use .b to read only AL.
    PrototypeC.l Proto_GetVersion()
    PrototypeC.i Proto_GetRevision()
    PrototypeC.i Proto_GetError()
    PrototypeC.b Proto_SetError(Fmt.p-utf8, Message.p-utf8)
    PrototypeC.b Proto_ClearError()
    PrototypeC.b Proto_OutOfMemory()

    PrototypeC.b Proto_Init(Flags.l)
    PrototypeC   Proto_Quit()
    PrototypeC.b Proto_InitSubSystem(Flags.l)
    PrototypeC   Proto_QuitSubSystem(Flags.l)
    PrototypeC.l Proto_WasInit(Flags.l)
    PrototypeC.b Proto_SetAppMetadata(AppName.p-utf8, AppVersion.p-utf8, AppIdentifier.p-utf8)
    PrototypeC.b Proto_SetAppMetadataProperty(Name.p-utf8, Value.p-utf8)
    PrototypeC.i Proto_GetAppMetadataProperty(Name.p-utf8)
    PrototypeC.b Proto_IsMainThread()
    PrototypeC.b Proto_RunOnMainThread(*Callback, *UserData, WaitComplete.b)

    PrototypeC.b Proto_SetHint(Name.p-utf8, Value.p-utf8)
    PrototypeC.b Proto_SetHintWithPriority(Name.p-utf8, Value.p-utf8, Priority.l)
    PrototypeC.i Proto_GetHint(Name.p-utf8)
    PrototypeC.b Proto_GetHintBoolean(Name.p-utf8, DefaultValue.b)
    PrototypeC.b Proto_ResetHint(Name.p-utf8)
    PrototypeC   Proto_ResetHints()
    PrototypeC.b Proto_AddHintCallback(Name.p-utf8, *Callback, *UserData)
    PrototypeC   Proto_RemoveHintCallback(Name.p-utf8, *Callback, *UserData)

    PrototypeC   Proto_Log(Fmt.p-utf8, Message.p-utf8)
    PrototypeC   Proto_LogMessage(Category.l, Priority.l, Fmt.p-utf8, Message.p-utf8)
    PrototypeC.l Proto_GetLogPriority(Category.l)
    PrototypeC   Proto_SetLogPriority(Category.l, Priority.l)
    PrototypeC   Proto_SetLogPriorities(Priority.l)
    PrototypeC   Proto_ResetLogPriorities()
    PrototypeC.b Proto_SetLogPriorityPrefix(Priority.l, Prefix.p-utf8)
    PrototypeC   Proto_GetLogOutputFunction(*OutCallback, *OutUserData)
    PrototypeC   Proto_SetLogOutputFunction(*Callback, *UserData)
    PrototypeC.i Proto_GetDefaultLogOutputFunction()

    PrototypeC.l Proto_CreateProperties()
    PrototypeC   Proto_DestroyProperties(Props.l)
    PrototypeC.b Proto_CopyProperties(SrcProps.l, DstProps.l)
    PrototypeC.b Proto_LockProperties(Props.l)
    PrototypeC   Proto_UnlockProperties(Props.l)
    PrototypeC.l Proto_GetGlobalProperties()
    PrototypeC.b Proto_HasProperty(Props.l, Name.p-utf8)
    PrototypeC.l Proto_GetPropertyType(Props.l, Name.p-utf8)
    PrototypeC.b Proto_ClearProperty(Props.l, Name.p-utf8)
    PrototypeC.b Proto_EnumerateProperties(Props.l, *Callback, *UserData)
    PrototypeC.b Proto_SetStringProperty(Props.l, Name.p-utf8, Value.p-utf8)
    PrototypeC.i Proto_GetStringProperty(Props.l, Name.p-utf8, *DefaultValue)
    PrototypeC.b Proto_SetNumberProperty(Props.l, Name.p-utf8, Value.q)
    PrototypeC.q Proto_GetNumberProperty(Props.l, Name.p-utf8, DefaultValue.q)
    PrototypeC.b Proto_SetFloatProperty(Props.l, Name.p-utf8, Value.f)
    PrototypeC.f Proto_GetFloatProperty(Props.l, Name.p-utf8, DefaultValue.f)
    PrototypeC.b Proto_SetBooleanProperty(Props.l, Name.p-utf8, Value.b)
    PrototypeC.b Proto_GetBooleanProperty(Props.l, Name.p-utf8, DefaultValue.b)
    PrototypeC.b Proto_SetPointerProperty(Props.l, Name.p-utf8, *Value)
    PrototypeC.i Proto_GetPointerProperty(Props.l, Name.p-utf8, *DefaultValue)
    PrototypeC.b Proto_SetPointerPropertyWithCleanup(Props.l, Name.p-utf8, *Value, *Cleanup, *UserData)

    PrototypeC   Proto_SetAssertionHandler(*Handler, *UserData)
    PrototypeC.i Proto_GetAssertionHandler(*OutUserData)
    PrototypeC.i Proto_GetDefaultAssertionHandler()
    PrototypeC.i Proto_GetAssertionReport()
    PrototypeC   Proto_ResetAssertionReport()
    PrototypeC.l Proto_ReportAssertion(*Data, *FunctionName, *FileName, LineNum.l)

    PrototypeC.b Proto_PollEvent(*Event)
    PrototypeC   Proto_PumpEvents()
    PrototypeC.b Proto_WaitEvent(*Event)
    PrototypeC.b Proto_WaitEventTimeout(*Event, TimeoutMS.l)
    PrototypeC.b Proto_PushEvent(*Event)
    PrototypeC.l Proto_PeepEvents(*Events, NumEvents.l, Action.l, MinType.l, MaxType.l)
    PrototypeC.b Proto_HasEvent(EventType.l)
    PrototypeC.b Proto_HasEvents(MinType.l, MaxType.l)
    PrototypeC   Proto_FlushEvent(EventType.l)
    PrototypeC   Proto_FlushEvents(MinType.l, MaxType.l)
    PrototypeC.b Proto_EventEnabled(EventType.l)
    PrototypeC   Proto_SetEventEnabled(EventType.l, Enabled.b)
    PrototypeC.l Proto_RegisterEvents(NumEvents.l)
    PrototypeC.b Proto_AddEventWatch(*Filter, *UserData)
    PrototypeC   Proto_RemoveEventWatch(*Filter, *UserData)
    PrototypeC   Proto_SetEventFilter(*Filter, *UserData)
    PrototypeC.b Proto_GetEventFilter(*OutFilter, *OutUserData)
    PrototypeC   Proto_FilterEvents(*Filter, *UserData)
    PrototypeC.l Proto_GetEventDescription(*Event, *Buf, BufLen.l)
    PrototypeC.i Proto_GetWindowFromEvent(*Event)

    PrototypeC   Proto_FreeMem(*Ptr)

    PrototypeC.b Proto_HasKeyboard()
    PrototypeC.b Proto_HasScreenKeyboardSupport()
    PrototypeC.i Proto_GetKeyboards(*OutCount)
    PrototypeC.i Proto_GetKeyboardNameForID(InstanceID.l)
    PrototypeC.i Proto_GetKeyboardFocus()
    PrototypeC.i Proto_GetKeyboardState(*OutNumKeys)
    PrototypeC   Proto_ResetKeyboard()
    PrototypeC.w Proto_GetModState()
    PrototypeC   Proto_SetModState(ModState.w)
    PrototypeC.l Proto_GetKeyFromScancode(Scancode.l, ModState.w, KeyEvent.b)
    PrototypeC.l Proto_GetScancodeFromKey(Key.l, *OutModState)
    PrototypeC.b Proto_SetScancodeName(Scancode.l, *Name)
    PrototypeC.i Proto_GetScancodeName(Scancode.l)
    PrototypeC.l Proto_GetScancodeFromName(Name.p-utf8)
    PrototypeC.i Proto_GetKeyName(Key.l)
    PrototypeC.l Proto_GetKeyFromName(Name.p-utf8)
    PrototypeC.b Proto_StartTextInput(*Window)
    PrototypeC.b Proto_StartTextInputWithProperties(*Window, Props.l)
    PrototypeC.b Proto_StopTextInput(*Window)
    PrototypeC.b Proto_TextInputActive(*Window)
    PrototypeC.b Proto_ClearComposition(*Window)
    PrototypeC.b Proto_SetTextInputArea(*Window, *Rect, Cursor.l)
    PrototypeC.b Proto_GetTextInputArea(*Window, *OutRect, *OutCursor)
    PrototypeC.b Proto_ScreenKeyboardShown(*Window)

    PrototypeC.b Proto_HasMouse()
    PrototypeC.i Proto_GetMice(*OutCount)
    PrototypeC.i Proto_GetMouseNameForID(InstanceID.l)
    PrototypeC.i Proto_GetMouseFocus()
    PrototypeC.l Proto_GetMouseState(*OutX, *OutY)
    PrototypeC.l Proto_GetGlobalMouseState(*OutX, *OutY)
    PrototypeC.l Proto_GetRelativeMouseState(*OutX, *OutY)
    PrototypeC   Proto_WarpMouseInWindow(*Window, X.f, Y.f)
    PrototypeC.b Proto_WarpMouseGlobal(X.f, Y.f)
    PrototypeC.b Proto_CaptureMouse(Enabled.b)
    PrototypeC.b Proto_SetWindowRelativeMouseMode(*Window, Enabled.b)
    PrototypeC.b Proto_GetWindowRelativeMouseMode(*Window)
    PrototypeC.b Proto_SetWindowMouseGrab(*Window, Grabbed.b)
    PrototypeC.b Proto_GetWindowMouseGrab(*Window)
    PrototypeC.b Proto_SetWindowMouseRect(*Window, *Rect)
    PrototypeC.i Proto_GetWindowMouseRect(*Window)
    PrototypeC.i Proto_CreateCursor(*Data, *Mask, W.l, H.l, HotX.l, HotY.l)
    PrototypeC.i Proto_CreateColorCursor(*Surface, HotX.l, HotY.l)
    PrototypeC.i Proto_CreateAnimatedCursor(*Frames, FrameCount.l, HotX.l, HotY.l)
    PrototypeC.i Proto_CreateSystemCursor(CursorID.l)
    PrototypeC.b Proto_SetCursor(*Cursor)
    PrototypeC.i Proto_GetCursor()
    PrototypeC.i Proto_GetDefaultCursor()
    PrototypeC   Proto_DestroyCursor(*Cursor)
    PrototypeC.b Proto_ShowCursor()
    PrototypeC.b Proto_HideCursor()
    PrototypeC.b Proto_CursorVisible()
    PrototypeC.b Proto_SetRelativeMouseTransform(*Callback, *UserData)

    PrototypeC.b Proto_HasJoystick()
    PrototypeC.i Proto_GetJoysticks(*OutCount)
    PrototypeC.i Proto_GetJoystickNameForID(InstanceID.l)
    PrototypeC.i Proto_GetJoystickPathForID(InstanceID.l)
    PrototypeC.l Proto_GetJoystickPlayerIndexForID(InstanceID.l)
    ; SDL_GUID is 16 bytes - returned via hidden first ptr arg on Win64 ABI
    PrototypeC   Proto_GetJoystickGUIDForID(*OutGUID, InstanceID.l)
    PrototypeC.w Proto_GetJoystickVendorForID(InstanceID.l)
    PrototypeC.w Proto_GetJoystickProductForID(InstanceID.l)
    PrototypeC.w Proto_GetJoystickProductVersionForID(InstanceID.l)
    PrototypeC.l Proto_GetJoystickTypeForID(InstanceID.l)
    PrototypeC.i Proto_OpenJoystick(InstanceID.l)
    PrototypeC.i Proto_GetJoystickFromID(InstanceID.l)
    PrototypeC.i Proto_GetJoystickFromPlayerIndex(PlayerIndex.l)
    PrototypeC.l Proto_GetJoystickProperties(*Joystick)
    PrototypeC.l Proto_GetJoystickID(*Joystick)
    PrototypeC.i Proto_GetJoystickName(*Joystick)
    PrototypeC.i Proto_GetJoystickPath(*Joystick)
    PrototypeC.l Proto_GetJoystickPlayerIndex(*Joystick)
    PrototypeC.b Proto_SetJoystickPlayerIndex(*Joystick, PlayerIndex.l)
    PrototypeC   Proto_GetJoystickGUID(*OutGUID, *Joystick)
    PrototypeC.w Proto_GetJoystickVendor(*Joystick)
    PrototypeC.w Proto_GetJoystickProduct(*Joystick)
    PrototypeC.w Proto_GetJoystickProductVersion(*Joystick)
    PrototypeC.w Proto_GetJoystickFirmwareVersion(*Joystick)
    PrototypeC.i Proto_GetJoystickSerial(*Joystick)
    PrototypeC.l Proto_GetJoystickType(*Joystick)
    PrototypeC.l Proto_GetJoystickConnectionState(*Joystick)
    PrototypeC.l Proto_GetJoystickPowerInfo(*Joystick, *OutPercent)
    PrototypeC.b Proto_JoystickConnected(*Joystick)
    PrototypeC   Proto_CloseJoystick(*Joystick)
    PrototypeC.l Proto_GetNumJoystickAxes(*Joystick)
    PrototypeC.l Proto_GetNumJoystickBalls(*Joystick)
    PrototypeC.l Proto_GetNumJoystickButtons(*Joystick)
    PrototypeC.l Proto_GetNumJoystickHats(*Joystick)
    PrototypeC.w Proto_GetJoystickAxis(*Joystick, Axis.l)
    PrototypeC.b Proto_GetJoystickAxisInitialState(*Joystick, Axis.l, *OutState)
    PrototypeC.b Proto_GetJoystickBall(*Joystick, Ball.l, *OutDx, *OutDy)
    PrototypeC.b Proto_GetJoystickButton(*Joystick, Button.l)
    PrototypeC.b Proto_GetJoystickHat(*Joystick, Hat.l)
    PrototypeC.b Proto_RumbleJoystick(*Joystick, LowFreq.w, HighFreq.w, DurationMS.l)
    PrototypeC.b Proto_RumbleJoystickTriggers(*Joystick, Left.w, Right.w, DurationMS.l)
    PrototypeC.b Proto_SetJoystickLED(*Joystick, R.b, G.b, B.b)
    PrototypeC.b Proto_SendJoystickEffect(*Joystick, *Data, Size.l)
    PrototypeC   Proto_UpdateJoysticks()
    PrototypeC   Proto_LockJoysticks()
    PrototypeC   Proto_UnlockJoysticks()
    PrototypeC.b Proto_TryLockJoysticks()
    PrototypeC   Proto_SetJoystickEventsEnabled(Enabled.b)
    PrototypeC.b Proto_JoystickEventsEnabled()
    PrototypeC.l Proto_AttachVirtualJoystick(*Desc)
    PrototypeC.b Proto_DetachVirtualJoystick(InstanceID.l)
    PrototypeC.b Proto_IsJoystickVirtual(InstanceID.l)
    PrototypeC.b Proto_SetJoystickVirtualAxis(*Joystick, Axis.l, Value.w)
    PrototypeC.b Proto_SetJoystickVirtualBall(*Joystick, Ball.l, XRel.w, YRel.w)
    PrototypeC.b Proto_SetJoystickVirtualButton(*Joystick, Button.l, Down.b)
    PrototypeC.b Proto_SetJoystickVirtualHat(*Joystick, Hat.l, Value.b)
    PrototypeC.b Proto_SetJoystickVirtualTouchpad(*Joystick, Touchpad.l, Finger.l, Down.b, X.f, Y.f, Pressure.f)
    PrototypeC.b Proto_SendJoystickVirtualSensorData(*Joystick, SensorType.l, SensorTimestamp.q, *Data, NumValues.l)

    PrototypeC.b Proto_HasGamepad()
    PrototypeC.i Proto_GetGamepads(*OutCount)
    PrototypeC.b Proto_IsGamepad(InstanceID.l)
    PrototypeC.i Proto_GetGamepadNameForID(InstanceID.l)
    PrototypeC.i Proto_GetGamepadPathForID(InstanceID.l)
    PrototypeC.l Proto_GetGamepadPlayerIndexForID(InstanceID.l)
    PrototypeC   Proto_GetGamepadGUIDForID(*OutGUID, InstanceID.l)
    PrototypeC.w Proto_GetGamepadVendorForID(InstanceID.l)
    PrototypeC.w Proto_GetGamepadProductForID(InstanceID.l)
    PrototypeC.w Proto_GetGamepadProductVersionForID(InstanceID.l)
    PrototypeC.l Proto_GetGamepadTypeForID(InstanceID.l)
    PrototypeC.l Proto_GetRealGamepadTypeForID(InstanceID.l)
    PrototypeC.i Proto_GetGamepadMappingForID(InstanceID.l)
    PrototypeC.i Proto_OpenGamepad(InstanceID.l)
    PrototypeC.i Proto_GetGamepadFromID(InstanceID.l)
    PrototypeC.i Proto_GetGamepadFromPlayerIndex(PlayerIndex.l)
    PrototypeC.l Proto_GetGamepadProperties(*Gamepad)
    PrototypeC.l Proto_GetGamepadID(*Gamepad)
    PrototypeC.i Proto_GetGamepadName(*Gamepad)
    PrototypeC.i Proto_GetGamepadPath(*Gamepad)
    PrototypeC.l Proto_GetGamepadPlayerIndex(*Gamepad)
    PrototypeC.b Proto_SetGamepadPlayerIndex(*Gamepad, PlayerIndex.l)
    PrototypeC.w Proto_GetGamepadVendor(*Gamepad)
    PrototypeC.w Proto_GetGamepadProduct(*Gamepad)
    PrototypeC.w Proto_GetGamepadProductVersion(*Gamepad)
    PrototypeC.w Proto_GetGamepadFirmwareVersion(*Gamepad)
    PrototypeC.i Proto_GetGamepadSerial(*Gamepad)
    PrototypeC.q Proto_GetGamepadSteamHandle(*Gamepad)
    PrototypeC.l Proto_GetGamepadType(*Gamepad)
    PrototypeC.l Proto_GetRealGamepadType(*Gamepad)
    PrototypeC.l Proto_GetGamepadConnectionState(*Gamepad)
    PrototypeC.l Proto_GetGamepadPowerInfo(*Gamepad, *OutPercent)
    PrototypeC.b Proto_GamepadConnected(*Gamepad)
    PrototypeC.i Proto_GetGamepadJoystick(*Gamepad)
    PrototypeC.i Proto_GetGamepadMapping(*Gamepad)
    PrototypeC.i Proto_GetGamepadBindings(*Gamepad, *OutCount)
    PrototypeC   Proto_CloseGamepad(*Gamepad)
    PrototypeC.b Proto_GamepadHasAxis(*Gamepad, Axis.l)
    PrototypeC.b Proto_GamepadHasButton(*Gamepad, Button.l)
    PrototypeC.b Proto_GamepadHasCapSense(*Gamepad, CapSenseType.l)
    PrototypeC.b Proto_GamepadHasSensor(*Gamepad, SensorType.l)
    PrototypeC.w Proto_GetGamepadAxis(*Gamepad, Axis.l)
    PrototypeC.b Proto_GetGamepadButton(*Gamepad, Button.l)
    PrototypeC.l Proto_GetGamepadButtonLabel(*Gamepad, Button.l)
    PrototypeC.l Proto_GetGamepadButtonLabelForType(GamepadType.l, Button.l)
    PrototypeC.b Proto_GetGamepadCapSense(*Gamepad, CapSenseType.l)
    PrototypeC.l Proto_GetNumGamepadTouchpads(*Gamepad)
    PrototypeC.l Proto_GetNumGamepadTouchpadFingers(*Gamepad, Touchpad.l)
    PrototypeC.b Proto_GetGamepadTouchpadFinger(*Gamepad, Touchpad.l, Finger.l, *OutDown, *OutX, *OutY, *OutPressure)
    PrototypeC.b Proto_SetGamepadSensorEnabled(*Gamepad, SensorType.l, Enabled.b)
    PrototypeC.b Proto_GamepadSensorEnabled(*Gamepad, SensorType.l)
    PrototypeC.b Proto_GetGamepadSensorData(*Gamepad, SensorType.l, *Data, NumValues.l)
    PrototypeC.f Proto_GetGamepadSensorDataRate(*Gamepad, SensorType.l)
    PrototypeC.i Proto_GetGamepadStringForAxis(Axis.l)
    PrototypeC.i Proto_GetGamepadStringForButton(Button.l)
    PrototypeC.i Proto_GetGamepadStringForType(GamepadType.l)
    PrototypeC.l Proto_GetGamepadAxisFromString(S.p-utf8)
    PrototypeC.l Proto_GetGamepadButtonFromString(S.p-utf8)
    PrototypeC.l Proto_GetGamepadTypeFromString(S.p-utf8)
    PrototypeC.i Proto_GetGamepadAppleSFSymbolsNameForAxis(*Gamepad, Axis.l)
    PrototypeC.i Proto_GetGamepadAppleSFSymbolsNameForButton(*Gamepad, Button.l)
    PrototypeC.b Proto_RumbleGamepad(*Gamepad, LowFreq.w, HighFreq.w, DurationMS.l)
    PrototypeC.b Proto_RumbleGamepadTriggers(*Gamepad, Left.w, Right.w, DurationMS.l)
    PrototypeC.b Proto_SetGamepadLED(*Gamepad, R.b, G.b, B.b)
    PrototypeC.b Proto_SendGamepadEffect(*Gamepad, *Data, Size.l)
    PrototypeC.l Proto_AddGamepadMapping(Mapping.p-utf8)
    PrototypeC.l Proto_AddGamepadMappingsFromFile(File.p-utf8)
    PrototypeC.l Proto_AddGamepadMappingsFromIO(*IOStream, CloseIO.b)
    PrototypeC.b Proto_ReloadGamepadMappings()
    PrototypeC.i Proto_GetGamepadMappings(*OutCount)
    PrototypeC.i Proto_GetGamepadMappingForGUID(*GUID)        ; GUID passed by value via hidden ptr
    PrototypeC.b Proto_SetGamepadMapping(InstanceID.l, Mapping.p-utf8)
    PrototypeC   Proto_UpdateGamepads()
    PrototypeC   Proto_SetGamepadEventsEnabled(Enabled.b)
    PrototypeC.b Proto_GamepadEventsEnabled()

    PrototypeC.i Proto_GetTouchDevices(*OutCount)
    PrototypeC.i Proto_GetTouchDeviceName(TouchID.q)
    PrototypeC.l Proto_GetTouchDeviceType(TouchID.q)
    PrototypeC.i Proto_GetTouchFingers(TouchID.q, *OutCount)

    PrototypeC.l Proto_GetPenDeviceType(PenID.l)

    PrototypeC.i Proto_GetSensors(*OutCount)
    PrototypeC.i Proto_GetSensorNameForID(InstanceID.l)
    PrototypeC.l Proto_GetSensorTypeForID(InstanceID.l)
    PrototypeC.l Proto_GetSensorNonPortableTypeForID(InstanceID.l)
    PrototypeC.i Proto_OpenSensor(InstanceID.l)
    PrototypeC.i Proto_GetSensorFromID(InstanceID.l)
    PrototypeC.l Proto_GetSensorProperties(*Sensor)
    PrototypeC.l Proto_GetSensorID(*Sensor)
    PrototypeC.i Proto_GetSensorName(*Sensor)
    PrototypeC.l Proto_GetSensorType(*Sensor)
    PrototypeC.l Proto_GetSensorNonPortableType(*Sensor)
    PrototypeC.b Proto_GetSensorData(*Sensor, *FloatData, NumValues.l)
    PrototypeC   Proto_CloseSensor(*Sensor)
    PrototypeC   Proto_UpdateSensors()
    ;}

    ;{ Function pointers
    Global pGetVersion.Proto_GetVersion
    Global pGetRevision.Proto_GetRevision
    Global pGetError.Proto_GetError
    Global pSetError.Proto_SetError
    Global pClearError.Proto_ClearError
    Global pOutOfMemory.Proto_OutOfMemory

    Global pInit.Proto_Init
    Global pQuit.Proto_Quit
    Global pInitSubSystem.Proto_InitSubSystem
    Global pQuitSubSystem.Proto_QuitSubSystem
    Global pWasInit.Proto_WasInit
    Global pSetAppMetadata.Proto_SetAppMetadata
    Global pSetAppMetadataProperty.Proto_SetAppMetadataProperty
    Global pGetAppMetadataProperty.Proto_GetAppMetadataProperty
    Global pIsMainThread.Proto_IsMainThread
    Global pRunOnMainThread.Proto_RunOnMainThread

    Global pSetHint.Proto_SetHint
    Global pSetHintWithPriority.Proto_SetHintWithPriority
    Global pGetHint.Proto_GetHint
    Global pGetHintBoolean.Proto_GetHintBoolean
    Global pResetHint.Proto_ResetHint
    Global pResetHints.Proto_ResetHints
    Global pAddHintCallback.Proto_AddHintCallback
    Global pRemoveHintCallback.Proto_RemoveHintCallback

    Global pLog.Proto_Log
    Global pLogMessage.Proto_LogMessage
    Global pGetLogPriority.Proto_GetLogPriority
    Global pSetLogPriority.Proto_SetLogPriority
    Global pSetLogPriorities.Proto_SetLogPriorities
    Global pResetLogPriorities.Proto_ResetLogPriorities
    Global pSetLogPriorityPrefix.Proto_SetLogPriorityPrefix
    Global pGetLogOutputFunction.Proto_GetLogOutputFunction
    Global pSetLogOutputFunction.Proto_SetLogOutputFunction
    Global pGetDefaultLogOutputFunction.Proto_GetDefaultLogOutputFunction

    Global pCreateProperties.Proto_CreateProperties
    Global pDestroyProperties.Proto_DestroyProperties
    Global pCopyProperties.Proto_CopyProperties
    Global pLockProperties.Proto_LockProperties
    Global pUnlockProperties.Proto_UnlockProperties
    Global pGetGlobalProperties.Proto_GetGlobalProperties
    Global pHasProperty.Proto_HasProperty
    Global pGetPropertyType.Proto_GetPropertyType
    Global pClearProperty.Proto_ClearProperty
    Global pEnumerateProperties.Proto_EnumerateProperties
    Global pSetStringProperty.Proto_SetStringProperty
    Global pGetStringProperty.Proto_GetStringProperty
    Global pSetNumberProperty.Proto_SetNumberProperty
    Global pGetNumberProperty.Proto_GetNumberProperty
    Global pSetFloatProperty.Proto_SetFloatProperty
    Global pGetFloatProperty.Proto_GetFloatProperty
    Global pSetBooleanProperty.Proto_SetBooleanProperty
    Global pGetBooleanProperty.Proto_GetBooleanProperty
    Global pSetPointerProperty.Proto_SetPointerProperty
    Global pGetPointerProperty.Proto_GetPointerProperty
    Global pSetPointerPropertyWithCleanup.Proto_SetPointerPropertyWithCleanup

    Global pSetAssertionHandler.Proto_SetAssertionHandler
    Global pGetAssertionHandler.Proto_GetAssertionHandler
    Global pGetDefaultAssertionHandler.Proto_GetDefaultAssertionHandler
    Global pGetAssertionReport.Proto_GetAssertionReport
    Global pResetAssertionReport.Proto_ResetAssertionReport
    Global pReportAssertion.Proto_ReportAssertion

    Global pPollEvent.Proto_PollEvent
    Global pPumpEvents.Proto_PumpEvents
    Global pWaitEvent.Proto_WaitEvent
    Global pWaitEventTimeout.Proto_WaitEventTimeout
    Global pPushEvent.Proto_PushEvent
    Global pPeepEvents.Proto_PeepEvents
    Global pHasEvent.Proto_HasEvent
    Global pHasEvents.Proto_HasEvents
    Global pFlushEvent.Proto_FlushEvent
    Global pFlushEvents.Proto_FlushEvents
    Global pEventEnabled.Proto_EventEnabled
    Global pSetEventEnabled.Proto_SetEventEnabled
    Global pRegisterEvents.Proto_RegisterEvents
    Global pAddEventWatch.Proto_AddEventWatch
    Global pRemoveEventWatch.Proto_RemoveEventWatch
    Global pSetEventFilter.Proto_SetEventFilter
    Global pGetEventFilter.Proto_GetEventFilter
    Global pFilterEvents.Proto_FilterEvents
    Global pGetEventDescription.Proto_GetEventDescription
    Global pGetWindowFromEvent.Proto_GetWindowFromEvent

    Global pFreeMem.Proto_FreeMem

    Global pHasKeyboard.Proto_HasKeyboard
    Global pHasScreenKeyboardSupport.Proto_HasScreenKeyboardSupport
    Global pGetKeyboards.Proto_GetKeyboards
    Global pGetKeyboardNameForID.Proto_GetKeyboardNameForID
    Global pGetKeyboardFocus.Proto_GetKeyboardFocus
    Global pGetKeyboardState.Proto_GetKeyboardState
    Global pResetKeyboard.Proto_ResetKeyboard
    Global pGetModState.Proto_GetModState
    Global pSetModState.Proto_SetModState
    Global pGetKeyFromScancode.Proto_GetKeyFromScancode
    Global pGetScancodeFromKey.Proto_GetScancodeFromKey
    Global pSetScancodeName.Proto_SetScancodeName
    Global pGetScancodeName.Proto_GetScancodeName
    Global pGetScancodeFromName.Proto_GetScancodeFromName
    Global pGetKeyName.Proto_GetKeyName
    Global pGetKeyFromName.Proto_GetKeyFromName
    Global pStartTextInput.Proto_StartTextInput
    Global pStartTextInputWithProperties.Proto_StartTextInputWithProperties
    Global pStopTextInput.Proto_StopTextInput
    Global pTextInputActive.Proto_TextInputActive
    Global pClearComposition.Proto_ClearComposition
    Global pSetTextInputArea.Proto_SetTextInputArea
    Global pGetTextInputArea.Proto_GetTextInputArea
    Global pScreenKeyboardShown.Proto_ScreenKeyboardShown

    Global pHasMouse.Proto_HasMouse
    Global pGetMice.Proto_GetMice
    Global pGetMouseNameForID.Proto_GetMouseNameForID
    Global pGetMouseFocus.Proto_GetMouseFocus
    Global pGetMouseState.Proto_GetMouseState
    Global pGetGlobalMouseState.Proto_GetGlobalMouseState
    Global pGetRelativeMouseState.Proto_GetRelativeMouseState
    Global pWarpMouseInWindow.Proto_WarpMouseInWindow
    Global pWarpMouseGlobal.Proto_WarpMouseGlobal
    Global pCaptureMouse.Proto_CaptureMouse
    Global pSetWindowRelativeMouseMode.Proto_SetWindowRelativeMouseMode
    Global pGetWindowRelativeMouseMode.Proto_GetWindowRelativeMouseMode
    Global pSetWindowMouseGrab.Proto_SetWindowMouseGrab
    Global pGetWindowMouseGrab.Proto_GetWindowMouseGrab
    Global pSetWindowMouseRect.Proto_SetWindowMouseRect
    Global pGetWindowMouseRect.Proto_GetWindowMouseRect
    Global pCreateCursor.Proto_CreateCursor
    Global pCreateColorCursor.Proto_CreateColorCursor
    Global pCreateAnimatedCursor.Proto_CreateAnimatedCursor
    Global pCreateSystemCursor.Proto_CreateSystemCursor
    Global pSetCursor.Proto_SetCursor
    Global pGetCursor.Proto_GetCursor
    Global pGetDefaultCursor.Proto_GetDefaultCursor
    Global pDestroyCursor.Proto_DestroyCursor
    Global pShowCursor.Proto_ShowCursor
    Global pHideCursor.Proto_HideCursor
    Global pCursorVisible.Proto_CursorVisible
    Global pSetRelativeMouseTransform.Proto_SetRelativeMouseTransform

    Global pHasJoystick.Proto_HasJoystick
    Global pGetJoysticks.Proto_GetJoysticks
    Global pGetJoystickNameForID.Proto_GetJoystickNameForID
    Global pGetJoystickPathForID.Proto_GetJoystickPathForID
    Global pGetJoystickPlayerIndexForID.Proto_GetJoystickPlayerIndexForID
    Global pGetJoystickGUIDForID.Proto_GetJoystickGUIDForID
    Global pGetJoystickVendorForID.Proto_GetJoystickVendorForID
    Global pGetJoystickProductForID.Proto_GetJoystickProductForID
    Global pGetJoystickProductVersionForID.Proto_GetJoystickProductVersionForID
    Global pGetJoystickTypeForID.Proto_GetJoystickTypeForID
    Global pOpenJoystick.Proto_OpenJoystick
    Global pGetJoystickFromID.Proto_GetJoystickFromID
    Global pGetJoystickFromPlayerIndex.Proto_GetJoystickFromPlayerIndex
    Global pGetJoystickProperties.Proto_GetJoystickProperties
    Global pGetJoystickID.Proto_GetJoystickID
    Global pGetJoystickName.Proto_GetJoystickName
    Global pGetJoystickPath.Proto_GetJoystickPath
    Global pGetJoystickPlayerIndex.Proto_GetJoystickPlayerIndex
    Global pSetJoystickPlayerIndex.Proto_SetJoystickPlayerIndex
    Global pGetJoystickGUID.Proto_GetJoystickGUID
    Global pGetJoystickVendor.Proto_GetJoystickVendor
    Global pGetJoystickProduct.Proto_GetJoystickProduct
    Global pGetJoystickProductVersion.Proto_GetJoystickProductVersion
    Global pGetJoystickFirmwareVersion.Proto_GetJoystickFirmwareVersion
    Global pGetJoystickSerial.Proto_GetJoystickSerial
    Global pGetJoystickType.Proto_GetJoystickType
    Global pGetJoystickConnectionState.Proto_GetJoystickConnectionState
    Global pGetJoystickPowerInfo.Proto_GetJoystickPowerInfo
    Global pJoystickConnected.Proto_JoystickConnected
    Global pCloseJoystick.Proto_CloseJoystick
    Global pGetNumJoystickAxes.Proto_GetNumJoystickAxes
    Global pGetNumJoystickBalls.Proto_GetNumJoystickBalls
    Global pGetNumJoystickButtons.Proto_GetNumJoystickButtons
    Global pGetNumJoystickHats.Proto_GetNumJoystickHats
    Global pGetJoystickAxis.Proto_GetJoystickAxis
    Global pGetJoystickAxisInitialState.Proto_GetJoystickAxisInitialState
    Global pGetJoystickBall.Proto_GetJoystickBall
    Global pGetJoystickButton.Proto_GetJoystickButton
    Global pGetJoystickHat.Proto_GetJoystickHat
    Global pRumbleJoystick.Proto_RumbleJoystick
    Global pRumbleJoystickTriggers.Proto_RumbleJoystickTriggers
    Global pSetJoystickLED.Proto_SetJoystickLED
    Global pSendJoystickEffect.Proto_SendJoystickEffect
    Global pUpdateJoysticks.Proto_UpdateJoysticks
    Global pLockJoysticks.Proto_LockJoysticks
    Global pUnlockJoysticks.Proto_UnlockJoysticks
    Global pTryLockJoysticks.Proto_TryLockJoysticks
    Global pSetJoystickEventsEnabled.Proto_SetJoystickEventsEnabled
    Global pJoystickEventsEnabled.Proto_JoystickEventsEnabled
    Global pAttachVirtualJoystick.Proto_AttachVirtualJoystick
    Global pDetachVirtualJoystick.Proto_DetachVirtualJoystick
    Global pIsJoystickVirtual.Proto_IsJoystickVirtual
    Global pSetJoystickVirtualAxis.Proto_SetJoystickVirtualAxis
    Global pSetJoystickVirtualBall.Proto_SetJoystickVirtualBall
    Global pSetJoystickVirtualButton.Proto_SetJoystickVirtualButton
    Global pSetJoystickVirtualHat.Proto_SetJoystickVirtualHat
    Global pSetJoystickVirtualTouchpad.Proto_SetJoystickVirtualTouchpad
    Global pSendJoystickVirtualSensorData.Proto_SendJoystickVirtualSensorData

    Global pHasGamepad.Proto_HasGamepad
    Global pGetGamepads.Proto_GetGamepads
    Global pIsGamepad.Proto_IsGamepad
    Global pGetGamepadNameForID.Proto_GetGamepadNameForID
    Global pGetGamepadPathForID.Proto_GetGamepadPathForID
    Global pGetGamepadPlayerIndexForID.Proto_GetGamepadPlayerIndexForID
    Global pGetGamepadGUIDForID.Proto_GetGamepadGUIDForID
    Global pGetGamepadVendorForID.Proto_GetGamepadVendorForID
    Global pGetGamepadProductForID.Proto_GetGamepadProductForID
    Global pGetGamepadProductVersionForID.Proto_GetGamepadProductVersionForID
    Global pGetGamepadTypeForID.Proto_GetGamepadTypeForID
    Global pGetRealGamepadTypeForID.Proto_GetRealGamepadTypeForID
    Global pGetGamepadMappingForID.Proto_GetGamepadMappingForID
    Global pOpenGamepad.Proto_OpenGamepad
    Global pGetGamepadFromID.Proto_GetGamepadFromID
    Global pGetGamepadFromPlayerIndex.Proto_GetGamepadFromPlayerIndex
    Global pGetGamepadProperties.Proto_GetGamepadProperties
    Global pGetGamepadID.Proto_GetGamepadID
    Global pGetGamepadName.Proto_GetGamepadName
    Global pGetGamepadPath.Proto_GetGamepadPath
    Global pGetGamepadPlayerIndex.Proto_GetGamepadPlayerIndex
    Global pSetGamepadPlayerIndex.Proto_SetGamepadPlayerIndex
    Global pGetGamepadVendor.Proto_GetGamepadVendor
    Global pGetGamepadProduct.Proto_GetGamepadProduct
    Global pGetGamepadProductVersion.Proto_GetGamepadProductVersion
    Global pGetGamepadFirmwareVersion.Proto_GetGamepadFirmwareVersion
    Global pGetGamepadSerial.Proto_GetGamepadSerial
    Global pGetGamepadSteamHandle.Proto_GetGamepadSteamHandle
    Global pGetGamepadType.Proto_GetGamepadType
    Global pGetRealGamepadType.Proto_GetRealGamepadType
    Global pGetGamepadConnectionState.Proto_GetGamepadConnectionState
    Global pGetGamepadPowerInfo.Proto_GetGamepadPowerInfo
    Global pGamepadConnected.Proto_GamepadConnected
    Global pGetGamepadJoystick.Proto_GetGamepadJoystick
    Global pGetGamepadMapping.Proto_GetGamepadMapping
    Global pGetGamepadBindings.Proto_GetGamepadBindings
    Global pCloseGamepad.Proto_CloseGamepad
    Global pGamepadHasAxis.Proto_GamepadHasAxis
    Global pGamepadHasButton.Proto_GamepadHasButton
    Global pGamepadHasCapSense.Proto_GamepadHasCapSense
    Global pGamepadHasSensor.Proto_GamepadHasSensor
    Global pGetGamepadAxis.Proto_GetGamepadAxis
    Global pGetGamepadButton.Proto_GetGamepadButton
    Global pGetGamepadButtonLabel.Proto_GetGamepadButtonLabel
    Global pGetGamepadButtonLabelForType.Proto_GetGamepadButtonLabelForType
    Global pGetGamepadCapSense.Proto_GetGamepadCapSense
    Global pGetNumGamepadTouchpads.Proto_GetNumGamepadTouchpads
    Global pGetNumGamepadTouchpadFingers.Proto_GetNumGamepadTouchpadFingers
    Global pGetGamepadTouchpadFinger.Proto_GetGamepadTouchpadFinger
    Global pSetGamepadSensorEnabled.Proto_SetGamepadSensorEnabled
    Global pGamepadSensorEnabled.Proto_GamepadSensorEnabled
    Global pGetGamepadSensorData.Proto_GetGamepadSensorData
    Global pGetGamepadSensorDataRate.Proto_GetGamepadSensorDataRate
    Global pGetGamepadStringForAxis.Proto_GetGamepadStringForAxis
    Global pGetGamepadStringForButton.Proto_GetGamepadStringForButton
    Global pGetGamepadStringForType.Proto_GetGamepadStringForType
    Global pGetGamepadAxisFromString.Proto_GetGamepadAxisFromString
    Global pGetGamepadButtonFromString.Proto_GetGamepadButtonFromString
    Global pGetGamepadTypeFromString.Proto_GetGamepadTypeFromString
    Global pGetGamepadAppleSFSymbolsNameForAxis.Proto_GetGamepadAppleSFSymbolsNameForAxis
    Global pGetGamepadAppleSFSymbolsNameForButton.Proto_GetGamepadAppleSFSymbolsNameForButton
    Global pRumbleGamepad.Proto_RumbleGamepad
    Global pRumbleGamepadTriggers.Proto_RumbleGamepadTriggers
    Global pSetGamepadLED.Proto_SetGamepadLED
    Global pSendGamepadEffect.Proto_SendGamepadEffect
    Global pAddGamepadMapping.Proto_AddGamepadMapping
    Global pAddGamepadMappingsFromFile.Proto_AddGamepadMappingsFromFile
    Global pAddGamepadMappingsFromIO.Proto_AddGamepadMappingsFromIO
    Global pReloadGamepadMappings.Proto_ReloadGamepadMappings
    Global pGetGamepadMappings.Proto_GetGamepadMappings
    Global pGetGamepadMappingForGUID.Proto_GetGamepadMappingForGUID
    Global pSetGamepadMapping.Proto_SetGamepadMapping
    Global pUpdateGamepads.Proto_UpdateGamepads
    Global pSetGamepadEventsEnabled.Proto_SetGamepadEventsEnabled
    Global pGamepadEventsEnabled.Proto_GamepadEventsEnabled

    Global pGetTouchDevices.Proto_GetTouchDevices
    Global pGetTouchDeviceName.Proto_GetTouchDeviceName
    Global pGetTouchDeviceType.Proto_GetTouchDeviceType
    Global pGetTouchFingers.Proto_GetTouchFingers

    Global pGetPenDeviceType.Proto_GetPenDeviceType

    Global pGetSensors.Proto_GetSensors
    Global pGetSensorNameForID.Proto_GetSensorNameForID
    Global pGetSensorTypeForID.Proto_GetSensorTypeForID
    Global pGetSensorNonPortableTypeForID.Proto_GetSensorNonPortableTypeForID
    Global pOpenSensor.Proto_OpenSensor
    Global pGetSensorFromID.Proto_GetSensorFromID
    Global pGetSensorProperties.Proto_GetSensorProperties
    Global pGetSensorID.Proto_GetSensorID
    Global pGetSensorName.Proto_GetSensorName
    Global pGetSensorType.Proto_GetSensorType
    Global pGetSensorNonPortableType.Proto_GetSensorNonPortableType
    Global pGetSensorData.Proto_GetSensorData
    Global pCloseSensor.Proto_CloseSensor
    Global pUpdateSensors.Proto_UpdateSensors
    ;}


    ;{ Public - Library management
    Procedure.b LoadLibrary(LibraryPath.s = "SDL3.dll")
        If Library
            ProcedureReturn #True
        EndIf

        Library = OpenLibrary(#PB_Any, LibraryPath)
        If Not Library
            ProcedureReturn #False
        EndIf

        pGetVersion              = GetFunction(Library, "SDL_GetVersion")
        pGetRevision             = GetFunction(Library, "SDL_GetRevision")
        pGetError                = GetFunction(Library, "SDL_GetError")
        pSetError                = GetFunction(Library, "SDL_SetError")
        pClearError              = GetFunction(Library, "SDL_ClearError")
        pOutOfMemory             = GetFunction(Library, "SDL_OutOfMemory")

        pInit                    = GetFunction(Library, "SDL_Init")
        pQuit                    = GetFunction(Library, "SDL_Quit")
        pInitSubSystem           = GetFunction(Library, "SDL_InitSubSystem")
        pQuitSubSystem           = GetFunction(Library, "SDL_QuitSubSystem")
        pWasInit                 = GetFunction(Library, "SDL_WasInit")
        pSetAppMetadata          = GetFunction(Library, "SDL_SetAppMetadata")
        pSetAppMetadataProperty  = GetFunction(Library, "SDL_SetAppMetadataProperty")
        pGetAppMetadataProperty  = GetFunction(Library, "SDL_GetAppMetadataProperty")
        pIsMainThread            = GetFunction(Library, "SDL_IsMainThread")
        pRunOnMainThread         = GetFunction(Library, "SDL_RunOnMainThread")

        pSetHint                 = GetFunction(Library, "SDL_SetHint")
        pSetHintWithPriority     = GetFunction(Library, "SDL_SetHintWithPriority")
        pGetHint                 = GetFunction(Library, "SDL_GetHint")
        pGetHintBoolean          = GetFunction(Library, "SDL_GetHintBoolean")
        pResetHint               = GetFunction(Library, "SDL_ResetHint")
        pResetHints              = GetFunction(Library, "SDL_ResetHints")
        pAddHintCallback         = GetFunction(Library, "SDL_AddHintCallback")
        pRemoveHintCallback      = GetFunction(Library, "SDL_RemoveHintCallback")

        pLog                          = GetFunction(Library, "SDL_Log")
        pLogMessage                   = GetFunction(Library, "SDL_LogMessage")
        pGetLogPriority               = GetFunction(Library, "SDL_GetLogPriority")
        pSetLogPriority               = GetFunction(Library, "SDL_SetLogPriority")
        pSetLogPriorities             = GetFunction(Library, "SDL_SetLogPriorities")
        pResetLogPriorities           = GetFunction(Library, "SDL_ResetLogPriorities")
        pSetLogPriorityPrefix         = GetFunction(Library, "SDL_SetLogPriorityPrefix")
        pGetLogOutputFunction         = GetFunction(Library, "SDL_GetLogOutputFunction")
        pSetLogOutputFunction         = GetFunction(Library, "SDL_SetLogOutputFunction")
        pGetDefaultLogOutputFunction  = GetFunction(Library, "SDL_GetDefaultLogOutputFunction")

        pCreateProperties                 = GetFunction(Library, "SDL_CreateProperties")
        pDestroyProperties                = GetFunction(Library, "SDL_DestroyProperties")
        pCopyProperties                   = GetFunction(Library, "SDL_CopyProperties")
        pLockProperties                   = GetFunction(Library, "SDL_LockProperties")
        pUnlockProperties                 = GetFunction(Library, "SDL_UnlockProperties")
        pGetGlobalProperties              = GetFunction(Library, "SDL_GetGlobalProperties")
        pHasProperty                      = GetFunction(Library, "SDL_HasProperty")
        pGetPropertyType                  = GetFunction(Library, "SDL_GetPropertyType")
        pClearProperty                    = GetFunction(Library, "SDL_ClearProperty")
        pEnumerateProperties              = GetFunction(Library, "SDL_EnumerateProperties")
        pSetStringProperty                = GetFunction(Library, "SDL_SetStringProperty")
        pGetStringProperty                = GetFunction(Library, "SDL_GetStringProperty")
        pSetNumberProperty                = GetFunction(Library, "SDL_SetNumberProperty")
        pGetNumberProperty                = GetFunction(Library, "SDL_GetNumberProperty")
        pSetFloatProperty                 = GetFunction(Library, "SDL_SetFloatProperty")
        pGetFloatProperty                 = GetFunction(Library, "SDL_GetFloatProperty")
        pSetBooleanProperty               = GetFunction(Library, "SDL_SetBooleanProperty")
        pGetBooleanProperty               = GetFunction(Library, "SDL_GetBooleanProperty")
        pSetPointerProperty               = GetFunction(Library, "SDL_SetPointerProperty")
        pGetPointerProperty               = GetFunction(Library, "SDL_GetPointerProperty")
        pSetPointerPropertyWithCleanup    = GetFunction(Library, "SDL_SetPointerPropertyWithCleanup")

        pSetAssertionHandler         = GetFunction(Library, "SDL_SetAssertionHandler")
        pGetAssertionHandler         = GetFunction(Library, "SDL_GetAssertionHandler")
        pGetDefaultAssertionHandler  = GetFunction(Library, "SDL_GetDefaultAssertionHandler")
        pGetAssertionReport          = GetFunction(Library, "SDL_GetAssertionReport")
        pResetAssertionReport        = GetFunction(Library, "SDL_ResetAssertionReport")
        pReportAssertion             = GetFunction(Library, "SDL_ReportAssertion")

        pPollEvent              = GetFunction(Library, "SDL_PollEvent")
        pPumpEvents             = GetFunction(Library, "SDL_PumpEvents")
        pWaitEvent              = GetFunction(Library, "SDL_WaitEvent")
        pWaitEventTimeout       = GetFunction(Library, "SDL_WaitEventTimeout")
        pPushEvent              = GetFunction(Library, "SDL_PushEvent")
        pPeepEvents             = GetFunction(Library, "SDL_PeepEvents")
        pHasEvent               = GetFunction(Library, "SDL_HasEvent")
        pHasEvents              = GetFunction(Library, "SDL_HasEvents")
        pFlushEvent             = GetFunction(Library, "SDL_FlushEvent")
        pFlushEvents            = GetFunction(Library, "SDL_FlushEvents")
        pEventEnabled           = GetFunction(Library, "SDL_EventEnabled")
        pSetEventEnabled        = GetFunction(Library, "SDL_SetEventEnabled")
        pRegisterEvents         = GetFunction(Library, "SDL_RegisterEvents")
        pAddEventWatch          = GetFunction(Library, "SDL_AddEventWatch")
        pRemoveEventWatch       = GetFunction(Library, "SDL_RemoveEventWatch")
        pSetEventFilter         = GetFunction(Library, "SDL_SetEventFilter")
        pGetEventFilter         = GetFunction(Library, "SDL_GetEventFilter")
        pFilterEvents           = GetFunction(Library, "SDL_FilterEvents")
        pGetEventDescription    = GetFunction(Library, "SDL_GetEventDescription")
        pGetWindowFromEvent     = GetFunction(Library, "SDL_GetWindowFromEvent")

        pFreeMem                = GetFunction(Library, "SDL_free")

        pHasKeyboard                    = GetFunction(Library, "SDL_HasKeyboard")
        pHasScreenKeyboardSupport       = GetFunction(Library, "SDL_HasScreenKeyboardSupport")
        pGetKeyboards                   = GetFunction(Library, "SDL_GetKeyboards")
        pGetKeyboardNameForID           = GetFunction(Library, "SDL_GetKeyboardNameForID")
        pGetKeyboardFocus               = GetFunction(Library, "SDL_GetKeyboardFocus")
        pGetKeyboardState               = GetFunction(Library, "SDL_GetKeyboardState")
        pResetKeyboard                  = GetFunction(Library, "SDL_ResetKeyboard")
        pGetModState                    = GetFunction(Library, "SDL_GetModState")
        pSetModState                    = GetFunction(Library, "SDL_SetModState")
        pGetKeyFromScancode             = GetFunction(Library, "SDL_GetKeyFromScancode")
        pGetScancodeFromKey             = GetFunction(Library, "SDL_GetScancodeFromKey")
        pSetScancodeName                = GetFunction(Library, "SDL_SetScancodeName")
        pGetScancodeName                = GetFunction(Library, "SDL_GetScancodeName")
        pGetScancodeFromName            = GetFunction(Library, "SDL_GetScancodeFromName")
        pGetKeyName                     = GetFunction(Library, "SDL_GetKeyName")
        pGetKeyFromName                 = GetFunction(Library, "SDL_GetKeyFromName")
        pStartTextInput                 = GetFunction(Library, "SDL_StartTextInput")
        pStartTextInputWithProperties   = GetFunction(Library, "SDL_StartTextInputWithProperties")
        pStopTextInput                  = GetFunction(Library, "SDL_StopTextInput")
        pTextInputActive                = GetFunction(Library, "SDL_TextInputActive")
        pClearComposition               = GetFunction(Library, "SDL_ClearComposition")
        pSetTextInputArea               = GetFunction(Library, "SDL_SetTextInputArea")
        pGetTextInputArea               = GetFunction(Library, "SDL_GetTextInputArea")
        pScreenKeyboardShown            = GetFunction(Library, "SDL_ScreenKeyboardShown")

        pHasMouse                       = GetFunction(Library, "SDL_HasMouse")
        pGetMice                        = GetFunction(Library, "SDL_GetMice")
        pGetMouseNameForID              = GetFunction(Library, "SDL_GetMouseNameForID")
        pGetMouseFocus                  = GetFunction(Library, "SDL_GetMouseFocus")
        pGetMouseState                  = GetFunction(Library, "SDL_GetMouseState")
        pGetGlobalMouseState            = GetFunction(Library, "SDL_GetGlobalMouseState")
        pGetRelativeMouseState          = GetFunction(Library, "SDL_GetRelativeMouseState")
        pWarpMouseInWindow              = GetFunction(Library, "SDL_WarpMouseInWindow")
        pWarpMouseGlobal                = GetFunction(Library, "SDL_WarpMouseGlobal")
        pCaptureMouse                   = GetFunction(Library, "SDL_CaptureMouse")
        pSetWindowRelativeMouseMode     = GetFunction(Library, "SDL_SetWindowRelativeMouseMode")
        pGetWindowRelativeMouseMode     = GetFunction(Library, "SDL_GetWindowRelativeMouseMode")
        pSetWindowMouseGrab             = GetFunction(Library, "SDL_SetWindowMouseGrab")
        pGetWindowMouseGrab             = GetFunction(Library, "SDL_GetWindowMouseGrab")
        pSetWindowMouseRect             = GetFunction(Library, "SDL_SetWindowMouseRect")
        pGetWindowMouseRect             = GetFunction(Library, "SDL_GetWindowMouseRect")
        pCreateCursor                   = GetFunction(Library, "SDL_CreateCursor")
        pCreateColorCursor              = GetFunction(Library, "SDL_CreateColorCursor")
        pCreateAnimatedCursor           = GetFunction(Library, "SDL_CreateAnimatedCursor")
        pCreateSystemCursor             = GetFunction(Library, "SDL_CreateSystemCursor")
        pSetCursor                      = GetFunction(Library, "SDL_SetCursor")
        pGetCursor                      = GetFunction(Library, "SDL_GetCursor")
        pGetDefaultCursor               = GetFunction(Library, "SDL_GetDefaultCursor")
        pDestroyCursor                  = GetFunction(Library, "SDL_DestroyCursor")
        pShowCursor                     = GetFunction(Library, "SDL_ShowCursor")
        pHideCursor                     = GetFunction(Library, "SDL_HideCursor")
        pCursorVisible                  = GetFunction(Library, "SDL_CursorVisible")
        pSetRelativeMouseTransform      = GetFunction(Library, "SDL_SetRelativeMouseTransform")

        pHasJoystick                       = GetFunction(Library, "SDL_HasJoystick")
        pGetJoysticks                      = GetFunction(Library, "SDL_GetJoysticks")
        pGetJoystickNameForID              = GetFunction(Library, "SDL_GetJoystickNameForID")
        pGetJoystickPathForID              = GetFunction(Library, "SDL_GetJoystickPathForID")
        pGetJoystickPlayerIndexForID       = GetFunction(Library, "SDL_GetJoystickPlayerIndexForID")
        pGetJoystickGUIDForID              = GetFunction(Library, "SDL_GetJoystickGUIDForID")
        pGetJoystickVendorForID            = GetFunction(Library, "SDL_GetJoystickVendorForID")
        pGetJoystickProductForID           = GetFunction(Library, "SDL_GetJoystickProductForID")
        pGetJoystickProductVersionForID    = GetFunction(Library, "SDL_GetJoystickProductVersionForID")
        pGetJoystickTypeForID              = GetFunction(Library, "SDL_GetJoystickTypeForID")
        pOpenJoystick                      = GetFunction(Library, "SDL_OpenJoystick")
        pGetJoystickFromID                 = GetFunction(Library, "SDL_GetJoystickFromID")
        pGetJoystickFromPlayerIndex        = GetFunction(Library, "SDL_GetJoystickFromPlayerIndex")
        pGetJoystickProperties             = GetFunction(Library, "SDL_GetJoystickProperties")
        pGetJoystickID                     = GetFunction(Library, "SDL_GetJoystickID")
        pGetJoystickName                   = GetFunction(Library, "SDL_GetJoystickName")
        pGetJoystickPath                   = GetFunction(Library, "SDL_GetJoystickPath")
        pGetJoystickPlayerIndex            = GetFunction(Library, "SDL_GetJoystickPlayerIndex")
        pSetJoystickPlayerIndex            = GetFunction(Library, "SDL_SetJoystickPlayerIndex")
        pGetJoystickGUID                   = GetFunction(Library, "SDL_GetJoystickGUID")
        pGetJoystickVendor                 = GetFunction(Library, "SDL_GetJoystickVendor")
        pGetJoystickProduct                = GetFunction(Library, "SDL_GetJoystickProduct")
        pGetJoystickProductVersion         = GetFunction(Library, "SDL_GetJoystickProductVersion")
        pGetJoystickFirmwareVersion        = GetFunction(Library, "SDL_GetJoystickFirmwareVersion")
        pGetJoystickSerial                 = GetFunction(Library, "SDL_GetJoystickSerial")
        pGetJoystickType                   = GetFunction(Library, "SDL_GetJoystickType")
        pGetJoystickConnectionState        = GetFunction(Library, "SDL_GetJoystickConnectionState")
        pGetJoystickPowerInfo              = GetFunction(Library, "SDL_GetJoystickPowerInfo")
        pJoystickConnected                 = GetFunction(Library, "SDL_JoystickConnected")
        pCloseJoystick                     = GetFunction(Library, "SDL_CloseJoystick")
        pGetNumJoystickAxes                = GetFunction(Library, "SDL_GetNumJoystickAxes")
        pGetNumJoystickBalls               = GetFunction(Library, "SDL_GetNumJoystickBalls")
        pGetNumJoystickButtons             = GetFunction(Library, "SDL_GetNumJoystickButtons")
        pGetNumJoystickHats                = GetFunction(Library, "SDL_GetNumJoystickHats")
        pGetJoystickAxis                   = GetFunction(Library, "SDL_GetJoystickAxis")
        pGetJoystickAxisInitialState       = GetFunction(Library, "SDL_GetJoystickAxisInitialState")
        pGetJoystickBall                   = GetFunction(Library, "SDL_GetJoystickBall")
        pGetJoystickButton                 = GetFunction(Library, "SDL_GetJoystickButton")
        pGetJoystickHat                    = GetFunction(Library, "SDL_GetJoystickHat")
        pRumbleJoystick                    = GetFunction(Library, "SDL_RumbleJoystick")
        pRumbleJoystickTriggers            = GetFunction(Library, "SDL_RumbleJoystickTriggers")
        pSetJoystickLED                    = GetFunction(Library, "SDL_SetJoystickLED")
        pSendJoystickEffect                = GetFunction(Library, "SDL_SendJoystickEffect")
        pUpdateJoysticks                   = GetFunction(Library, "SDL_UpdateJoysticks")
        pLockJoysticks                     = GetFunction(Library, "SDL_LockJoysticks")
        pUnlockJoysticks                   = GetFunction(Library, "SDL_UnlockJoysticks")
        pTryLockJoysticks                  = GetFunction(Library, "SDL_TryLockJoysticks")
        pSetJoystickEventsEnabled          = GetFunction(Library, "SDL_SetJoystickEventsEnabled")
        pJoystickEventsEnabled             = GetFunction(Library, "SDL_JoystickEventsEnabled")
        pAttachVirtualJoystick             = GetFunction(Library, "SDL_AttachVirtualJoystick")
        pDetachVirtualJoystick             = GetFunction(Library, "SDL_DetachVirtualJoystick")
        pIsJoystickVirtual                 = GetFunction(Library, "SDL_IsJoystickVirtual")
        pSetJoystickVirtualAxis            = GetFunction(Library, "SDL_SetJoystickVirtualAxis")
        pSetJoystickVirtualBall            = GetFunction(Library, "SDL_SetJoystickVirtualBall")
        pSetJoystickVirtualButton          = GetFunction(Library, "SDL_SetJoystickVirtualButton")
        pSetJoystickVirtualHat             = GetFunction(Library, "SDL_SetJoystickVirtualHat")
        pSetJoystickVirtualTouchpad        = GetFunction(Library, "SDL_SetJoystickVirtualTouchpad")
        pSendJoystickVirtualSensorData     = GetFunction(Library, "SDL_SendJoystickVirtualSensorData")

        pHasGamepad                        = GetFunction(Library, "SDL_HasGamepad")
        pGetGamepads                       = GetFunction(Library, "SDL_GetGamepads")
        pIsGamepad                         = GetFunction(Library, "SDL_IsGamepad")
        pGetGamepadNameForID               = GetFunction(Library, "SDL_GetGamepadNameForID")
        pGetGamepadPathForID               = GetFunction(Library, "SDL_GetGamepadPathForID")
        pGetGamepadPlayerIndexForID        = GetFunction(Library, "SDL_GetGamepadPlayerIndexForID")
        pGetGamepadGUIDForID               = GetFunction(Library, "SDL_GetGamepadGUIDForID")
        pGetGamepadVendorForID             = GetFunction(Library, "SDL_GetGamepadVendorForID")
        pGetGamepadProductForID            = GetFunction(Library, "SDL_GetGamepadProductForID")
        pGetGamepadProductVersionForID     = GetFunction(Library, "SDL_GetGamepadProductVersionForID")
        pGetGamepadTypeForID               = GetFunction(Library, "SDL_GetGamepadTypeForID")
        pGetRealGamepadTypeForID           = GetFunction(Library, "SDL_GetRealGamepadTypeForID")
        pGetGamepadMappingForID            = GetFunction(Library, "SDL_GetGamepadMappingForID")
        pOpenGamepad                       = GetFunction(Library, "SDL_OpenGamepad")
        pGetGamepadFromID                  = GetFunction(Library, "SDL_GetGamepadFromID")
        pGetGamepadFromPlayerIndex         = GetFunction(Library, "SDL_GetGamepadFromPlayerIndex")
        pGetGamepadProperties              = GetFunction(Library, "SDL_GetGamepadProperties")
        pGetGamepadID                      = GetFunction(Library, "SDL_GetGamepadID")
        pGetGamepadName                    = GetFunction(Library, "SDL_GetGamepadName")
        pGetGamepadPath                    = GetFunction(Library, "SDL_GetGamepadPath")
        pGetGamepadPlayerIndex             = GetFunction(Library, "SDL_GetGamepadPlayerIndex")
        pSetGamepadPlayerIndex             = GetFunction(Library, "SDL_SetGamepadPlayerIndex")
        pGetGamepadVendor                  = GetFunction(Library, "SDL_GetGamepadVendor")
        pGetGamepadProduct                 = GetFunction(Library, "SDL_GetGamepadProduct")
        pGetGamepadProductVersion          = GetFunction(Library, "SDL_GetGamepadProductVersion")
        pGetGamepadFirmwareVersion         = GetFunction(Library, "SDL_GetGamepadFirmwareVersion")
        pGetGamepadSerial                  = GetFunction(Library, "SDL_GetGamepadSerial")
        pGetGamepadSteamHandle             = GetFunction(Library, "SDL_GetGamepadSteamHandle")
        pGetGamepadType                    = GetFunction(Library, "SDL_GetGamepadType")
        pGetRealGamepadType                = GetFunction(Library, "SDL_GetRealGamepadType")
        pGetGamepadConnectionState         = GetFunction(Library, "SDL_GetGamepadConnectionState")
        pGetGamepadPowerInfo               = GetFunction(Library, "SDL_GetGamepadPowerInfo")
        pGamepadConnected                  = GetFunction(Library, "SDL_GamepadConnected")
        pGetGamepadJoystick                = GetFunction(Library, "SDL_GetGamepadJoystick")
        pGetGamepadMapping                 = GetFunction(Library, "SDL_GetGamepadMapping")
        pGetGamepadBindings                = GetFunction(Library, "SDL_GetGamepadBindings")
        pCloseGamepad                      = GetFunction(Library, "SDL_CloseGamepad")
        pGamepadHasAxis                    = GetFunction(Library, "SDL_GamepadHasAxis")
        pGamepadHasButton                  = GetFunction(Library, "SDL_GamepadHasButton")
        pGamepadHasCapSense                = GetFunction(Library, "SDL_GamepadHasCapSense")
        pGamepadHasSensor                  = GetFunction(Library, "SDL_GamepadHasSensor")
        pGetGamepadAxis                    = GetFunction(Library, "SDL_GetGamepadAxis")
        pGetGamepadButton                  = GetFunction(Library, "SDL_GetGamepadButton")
        pGetGamepadButtonLabel             = GetFunction(Library, "SDL_GetGamepadButtonLabel")
        pGetGamepadButtonLabelForType      = GetFunction(Library, "SDL_GetGamepadButtonLabelForType")
        pGetGamepadCapSense                = GetFunction(Library, "SDL_GetGamepadCapSense")
        pGetNumGamepadTouchpads            = GetFunction(Library, "SDL_GetNumGamepadTouchpads")
        pGetNumGamepadTouchpadFingers      = GetFunction(Library, "SDL_GetNumGamepadTouchpadFingers")
        pGetGamepadTouchpadFinger          = GetFunction(Library, "SDL_GetGamepadTouchpadFinger")
        pSetGamepadSensorEnabled           = GetFunction(Library, "SDL_SetGamepadSensorEnabled")
        pGamepadSensorEnabled              = GetFunction(Library, "SDL_GamepadSensorEnabled")
        pGetGamepadSensorData              = GetFunction(Library, "SDL_GetGamepadSensorData")
        pGetGamepadSensorDataRate          = GetFunction(Library, "SDL_GetGamepadSensorDataRate")
        pGetGamepadStringForAxis           = GetFunction(Library, "SDL_GetGamepadStringForAxis")
        pGetGamepadStringForButton         = GetFunction(Library, "SDL_GetGamepadStringForButton")
        pGetGamepadStringForType           = GetFunction(Library, "SDL_GetGamepadStringForType")
        pGetGamepadAxisFromString          = GetFunction(Library, "SDL_GetGamepadAxisFromString")
        pGetGamepadButtonFromString        = GetFunction(Library, "SDL_GetGamepadButtonFromString")
        pGetGamepadTypeFromString          = GetFunction(Library, "SDL_GetGamepadTypeFromString")
        pGetGamepadAppleSFSymbolsNameForAxis   = GetFunction(Library, "SDL_GetGamepadAppleSFSymbolsNameForAxis")
        pGetGamepadAppleSFSymbolsNameForButton = GetFunction(Library, "SDL_GetGamepadAppleSFSymbolsNameForButton")
        pRumbleGamepad                     = GetFunction(Library, "SDL_RumbleGamepad")
        pRumbleGamepadTriggers             = GetFunction(Library, "SDL_RumbleGamepadTriggers")
        pSetGamepadLED                     = GetFunction(Library, "SDL_SetGamepadLED")
        pSendGamepadEffect                 = GetFunction(Library, "SDL_SendGamepadEffect")
        pAddGamepadMapping                 = GetFunction(Library, "SDL_AddGamepadMapping")
        pAddGamepadMappingsFromFile        = GetFunction(Library, "SDL_AddGamepadMappingsFromFile")
        pAddGamepadMappingsFromIO          = GetFunction(Library, "SDL_AddGamepadMappingsFromIO")
        pReloadGamepadMappings             = GetFunction(Library, "SDL_ReloadGamepadMappings")
        pGetGamepadMappings                = GetFunction(Library, "SDL_GetGamepadMappings")
        pGetGamepadMappingForGUID          = GetFunction(Library, "SDL_GetGamepadMappingForGUID")
        pSetGamepadMapping                 = GetFunction(Library, "SDL_SetGamepadMapping")
        pUpdateGamepads                    = GetFunction(Library, "SDL_UpdateGamepads")
        pSetGamepadEventsEnabled           = GetFunction(Library, "SDL_SetGamepadEventsEnabled")
        pGamepadEventsEnabled              = GetFunction(Library, "SDL_GamepadEventsEnabled")

        pGetTouchDevices                   = GetFunction(Library, "SDL_GetTouchDevices")
        pGetTouchDeviceName                = GetFunction(Library, "SDL_GetTouchDeviceName")
        pGetTouchDeviceType                = GetFunction(Library, "SDL_GetTouchDeviceType")
        pGetTouchFingers                   = GetFunction(Library, "SDL_GetTouchFingers")

        pGetPenDeviceType                  = GetFunction(Library, "SDL_GetPenDeviceType")

        pGetSensors                        = GetFunction(Library, "SDL_GetSensors")
        pGetSensorNameForID                = GetFunction(Library, "SDL_GetSensorNameForID")
        pGetSensorTypeForID                = GetFunction(Library, "SDL_GetSensorTypeForID")
        pGetSensorNonPortableTypeForID     = GetFunction(Library, "SDL_GetSensorNonPortableTypeForID")
        pOpenSensor                        = GetFunction(Library, "SDL_OpenSensor")
        pGetSensorFromID                   = GetFunction(Library, "SDL_GetSensorFromID")
        pGetSensorProperties               = GetFunction(Library, "SDL_GetSensorProperties")
        pGetSensorID                       = GetFunction(Library, "SDL_GetSensorID")
        pGetSensorName                     = GetFunction(Library, "SDL_GetSensorName")
        pGetSensorType                     = GetFunction(Library, "SDL_GetSensorType")
        pGetSensorNonPortableType          = GetFunction(Library, "SDL_GetSensorNonPortableType")
        pGetSensorData                     = GetFunction(Library, "SDL_GetSensorData")
        pCloseSensor                       = GetFunction(Library, "SDL_CloseSensor")
        pUpdateSensors                     = GetFunction(Library, "SDL_UpdateSensors")

        ; Required entry points: bail if the DLL doesn't expose them.
        If Not pGetVersion Or Not pGetError
            CloseLibrary(Library)
            Library = 0
            ProcedureReturn #False
        EndIf

        ProcedureReturn #True
    EndProcedure

    Procedure UnloadLibrary()
        If Library
            CloseLibrary(Library)
            Library = 0
        EndIf
    EndProcedure

    Procedure.b IsLoaded()
        ProcedureReturn Bool(Library <> 0)
    EndProcedure
    ;}


    ;{ Public - Error
    Procedure.s GetError()
        Protected *Cstr = pGetError()
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.b SetError(Message.s)
        ; Force "%s" + message so any % in user content isn't interpreted by printf.
        ProcedureReturn pSetError("%s", Message)
    EndProcedure

    Procedure.b ClearError()
        ProcedureReturn pClearError()
    EndProcedure

    Procedure.b OutOfMemory()
        ProcedureReturn pOutOfMemory()
    EndProcedure

    Procedure.b InvalidParamError(ParamName.s)
        ProcedureReturn SetError("Parameter '" + ParamName + "' is invalid")
    EndProcedure

    Procedure.b Unsupported()
        ProcedureReturn SetError("That operation is not supported")
    EndProcedure
    ;}


    ;{ Public - Version
    Procedure.l GetVersion()
        ProcedureReturn pGetVersion()
    EndProcedure

    Procedure.s GetRevision()
        Protected *Cstr = pGetRevision()
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l VersionNum(Major.l, Minor.l, Micro.l)
        ProcedureReturn Major * 1000000 + Minor * 1000 + Micro
    EndProcedure

    Procedure.l VersionNumMajor(Version.l)
        ProcedureReturn Version / 1000000
    EndProcedure

    Procedure.l VersionNumMinor(Version.l)
        ProcedureReturn (Version / 1000) % 1000
    EndProcedure

    Procedure.l VersionNumMicro(Version.l)
        ProcedureReturn Version % 1000
    EndProcedure

    Procedure.b VersionAtLeast(Major.l, Minor.l, Micro.l)
        ProcedureReturn Bool(GetVersion() >= VersionNum(Major, Minor, Micro))
    EndProcedure
    ;}


    ;{ Public - Init
    Procedure.b Init(Flags.l)
        ProcedureReturn pInit(Flags)
    EndProcedure

    Procedure Quit()
        pQuit()
    EndProcedure

    Procedure.b InitSubSystem(Flags.l)
        ProcedureReturn pInitSubSystem(Flags)
    EndProcedure

    Procedure QuitSubSystem(Flags.l)
        pQuitSubSystem(Flags)
    EndProcedure

    Procedure.l WasInit(Flags.l)
        ProcedureReturn pWasInit(Flags)
    EndProcedure

    Procedure.b SetAppMetadata(AppName.s, AppVersion.s, AppIdentifier.s)
        ProcedureReturn pSetAppMetadata(AppName, AppVersion, AppIdentifier)
    EndProcedure

    Procedure.b SetAppMetadataProperty(Name.s, Value.s)
        ProcedureReturn pSetAppMetadataProperty(Name, Value)
    EndProcedure

    Procedure.s GetAppMetadataProperty(Name.s)
        Protected *Cstr = pGetAppMetadataProperty(Name)
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.b IsMainThread()
        ProcedureReturn pIsMainThread()
    EndProcedure

    Procedure.b RunOnMainThread(*Callback, *UserData, WaitComplete.b)
        ProcedureReturn pRunOnMainThread(*Callback, *UserData, WaitComplete)
    EndProcedure
    ;}


    ;{ Public - Hints
    Procedure.b SetHint(Name.s, Value.s)
        ProcedureReturn pSetHint(Name, Value)
    EndProcedure

    Procedure.b SetHintWithPriority(Name.s, Value.s, Priority.l)
        ProcedureReturn pSetHintWithPriority(Name, Value, Priority)
    EndProcedure

    Procedure.s GetHint(Name.s)
        Protected *Cstr = pGetHint(Name)
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.b GetHintBoolean(Name.s, DefaultValue.b)
        ProcedureReturn pGetHintBoolean(Name, DefaultValue)
    EndProcedure

    Procedure.b ResetHint(Name.s)
        ProcedureReturn pResetHint(Name)
    EndProcedure

    Procedure ResetHints()
        pResetHints()
    EndProcedure

    Procedure.b AddHintCallback(Name.s, *Callback, *UserData)
        ProcedureReturn pAddHintCallback(Name, *Callback, *UserData)
    EndProcedure

    Procedure RemoveHintCallback(Name.s, *Callback, *UserData)
        pRemoveHintCallback(Name, *Callback, *UserData)
    EndProcedure
    ;}


    ;{ Public - Log  (varargs forms: hardcode "%s" so '%' in user content prints literally)
    Procedure LogApp(Message.s)
        pLog("%s", Message)
    EndProcedure

    Procedure LogMessage(Category.l, Priority.l, Message.s)
        pLogMessage(Category, Priority, "%s", Message)
    EndProcedure

    Procedure LogTrace(Category.l, Message.s)
        pLogMessage(Category, #SDL_LOG_PRIORITY_TRACE, "%s", Message)
    EndProcedure

    Procedure LogVerbose(Category.l, Message.s)
        pLogMessage(Category, #SDL_LOG_PRIORITY_VERBOSE, "%s", Message)
    EndProcedure

    Procedure LogDebug(Category.l, Message.s)
        pLogMessage(Category, #SDL_LOG_PRIORITY_DEBUG, "%s", Message)
    EndProcedure

    Procedure LogInfo(Category.l, Message.s)
        pLogMessage(Category, #SDL_LOG_PRIORITY_INFO, "%s", Message)
    EndProcedure

    Procedure LogWarn(Category.l, Message.s)
        pLogMessage(Category, #SDL_LOG_PRIORITY_WARN, "%s", Message)
    EndProcedure

    Procedure LogError(Category.l, Message.s)
        pLogMessage(Category, #SDL_LOG_PRIORITY_ERROR, "%s", Message)
    EndProcedure

    Procedure LogCritical(Category.l, Message.s)
        pLogMessage(Category, #SDL_LOG_PRIORITY_CRITICAL, "%s", Message)
    EndProcedure

    Procedure.l GetLogPriority(Category.l)
        ProcedureReturn pGetLogPriority(Category)
    EndProcedure

    Procedure SetLogPriority(Category.l, Priority.l)
        pSetLogPriority(Category, Priority)
    EndProcedure

    Procedure SetLogPriorities(Priority.l)
        pSetLogPriorities(Priority)
    EndProcedure

    Procedure ResetLogPriorities()
        pResetLogPriorities()
    EndProcedure

    Procedure.b SetLogPriorityPrefix(Priority.l, Prefix.s)
        ProcedureReturn pSetLogPriorityPrefix(Priority, Prefix)
    EndProcedure

    Procedure GetLogOutputFunction(*OutCallback, *OutUserData)
        pGetLogOutputFunction(*OutCallback, *OutUserData)
    EndProcedure

    Procedure SetLogOutputFunction(*Callback, *UserData)
        pSetLogOutputFunction(*Callback, *UserData)
    EndProcedure

    Procedure.i GetDefaultLogOutputFunction()
        ProcedureReturn pGetDefaultLogOutputFunction()
    EndProcedure
    ;}


    ;{ Public - Properties
    Procedure.l CreateProperties()
        ProcedureReturn pCreateProperties()
    EndProcedure

    Procedure DestroyProperties(Props.l)
        pDestroyProperties(Props)
    EndProcedure

    Procedure.b CopyProperties(SrcProps.l, DstProps.l)
        ProcedureReturn pCopyProperties(SrcProps, DstProps)
    EndProcedure

    Procedure.b LockProperties(Props.l)
        ProcedureReturn pLockProperties(Props)
    EndProcedure

    Procedure UnlockProperties(Props.l)
        pUnlockProperties(Props)
    EndProcedure

    Procedure.l GetGlobalProperties()
        ProcedureReturn pGetGlobalProperties()
    EndProcedure

    Procedure.b HasProperty(Props.l, Name.s)
        ProcedureReturn pHasProperty(Props, Name)
    EndProcedure

    Procedure.l GetPropertyType(Props.l, Name.s)
        ProcedureReturn pGetPropertyType(Props, Name)
    EndProcedure

    Procedure.b ClearProperty(Props.l, Name.s)
        ProcedureReturn pClearProperty(Props, Name)
    EndProcedure

    Procedure.b EnumerateProperties(Props.l, *Callback, *UserData)
        ProcedureReturn pEnumerateProperties(Props, *Callback, *UserData)
    EndProcedure

    Procedure.b SetStringProperty(Props.l, Name.s, Value.s)
        ProcedureReturn pSetStringProperty(Props, Name, Value)
    EndProcedure

    Procedure.s GetStringProperty(Props.l, Name.s, DefaultValue.s)
        ; If the property is missing/wrong-type, SDL would return its default_value pointer back -
        ; but a p-utf8 temp buffer goes out of scope before we can PeekS it. Handle default in PB.
        If pGetPropertyType(Props, Name) <> #SDL_PROPERTY_TYPE_STRING
            ProcedureReturn DefaultValue
        EndIf
        Protected *Cstr = pGetStringProperty(Props, Name, 0)
        If *Cstr = 0
            ProcedureReturn DefaultValue
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.b SetNumberProperty(Props.l, Name.s, Value.q)
        ProcedureReturn pSetNumberProperty(Props, Name, Value)
    EndProcedure

    Procedure.q GetNumberProperty(Props.l, Name.s, DefaultValue.q)
        ProcedureReturn pGetNumberProperty(Props, Name, DefaultValue)
    EndProcedure

    Procedure.b SetFloatProperty(Props.l, Name.s, Value.f)
        ProcedureReturn pSetFloatProperty(Props, Name, Value)
    EndProcedure

    Procedure.f GetFloatProperty(Props.l, Name.s, DefaultValue.f)
        ProcedureReturn pGetFloatProperty(Props, Name, DefaultValue)
    EndProcedure

    Procedure.b SetBooleanProperty(Props.l, Name.s, Value.b)
        ProcedureReturn pSetBooleanProperty(Props, Name, Value)
    EndProcedure

    Procedure.b GetBooleanProperty(Props.l, Name.s, DefaultValue.b)
        ProcedureReturn pGetBooleanProperty(Props, Name, DefaultValue)
    EndProcedure

    Procedure.b SetPointerProperty(Props.l, Name.s, *Value)
        ProcedureReturn pSetPointerProperty(Props, Name, *Value)
    EndProcedure

    Procedure.i GetPointerProperty(Props.l, Name.s, *DefaultValue)
        ProcedureReturn pGetPointerProperty(Props, Name, *DefaultValue)
    EndProcedure

    Procedure.b SetPointerPropertyWithCleanup(Props.l, Name.s, *Value, *Cleanup, *UserData)
        ProcedureReturn pSetPointerPropertyWithCleanup(Props, Name, *Value, *Cleanup, *UserData)
    EndProcedure
    ;}


    ;{ Public - Assert
    Procedure SetAssertionHandler(*Handler, *UserData)
        pSetAssertionHandler(*Handler, *UserData)
    EndProcedure

    Procedure.i GetAssertionHandler(*OutUserData)
        ProcedureReturn pGetAssertionHandler(*OutUserData)
    EndProcedure

    Procedure.i GetDefaultAssertionHandler()
        ProcedureReturn pGetDefaultAssertionHandler()
    EndProcedure

    Procedure.i GetAssertionReport()
        ProcedureReturn pGetAssertionReport()
    EndProcedure

    Procedure ResetAssertionReport()
        pResetAssertionReport()
    EndProcedure

    Procedure.l ReportAssertion(*Data.SDL_AssertData, *FunctionName, *FileName, LineNum.l)
        ProcedureReturn pReportAssertion(*Data, *FunctionName, *FileName, LineNum)
    EndProcedure
    ;}


    ;{ Public - Events
    Procedure.b PollEvent(*Event.SDL_Event)
        ProcedureReturn pPollEvent(*Event)
    EndProcedure

    Procedure PumpEvents()
        pPumpEvents()
    EndProcedure

    Procedure.b WaitEvent(*Event.SDL_Event)
        ProcedureReturn pWaitEvent(*Event)
    EndProcedure

    Procedure.b WaitEventTimeout(*Event.SDL_Event, TimeoutMS.l)
        ProcedureReturn pWaitEventTimeout(*Event, TimeoutMS)
    EndProcedure

    Procedure.b PushEvent(*Event.SDL_Event)
        ProcedureReturn pPushEvent(*Event)
    EndProcedure

    Procedure.l PeepEvents(*Events.SDL_Event, NumEvents.l, Action.l, MinType.l, MaxType.l)
        ProcedureReturn pPeepEvents(*Events, NumEvents, Action, MinType, MaxType)
    EndProcedure

    Procedure.b HasEvent(EventType.l)
        ProcedureReturn pHasEvent(EventType)
    EndProcedure

    Procedure.b HasEvents(MinType.l, MaxType.l)
        ProcedureReturn pHasEvents(MinType, MaxType)
    EndProcedure

    Procedure FlushEvent(EventType.l)
        pFlushEvent(EventType)
    EndProcedure

    Procedure FlushEvents(MinType.l, MaxType.l)
        pFlushEvents(MinType, MaxType)
    EndProcedure

    Procedure.b EventEnabled(EventType.l)
        ProcedureReturn pEventEnabled(EventType)
    EndProcedure

    Procedure SetEventEnabled(EventType.l, Enabled.b)
        pSetEventEnabled(EventType, Enabled)
    EndProcedure

    Procedure.l RegisterEvents(NumEvents.l)
        ProcedureReturn pRegisterEvents(NumEvents)
    EndProcedure

    Procedure.b AddEventWatch(*Filter, *UserData)
        ProcedureReturn pAddEventWatch(*Filter, *UserData)
    EndProcedure

    Procedure RemoveEventWatch(*Filter, *UserData)
        pRemoveEventWatch(*Filter, *UserData)
    EndProcedure

    Procedure SetEventFilter(*Filter, *UserData)
        pSetEventFilter(*Filter, *UserData)
    EndProcedure

    Procedure.b GetEventFilter(*OutFilter, *OutUserData)
        ProcedureReturn pGetEventFilter(*OutFilter, *OutUserData)
    EndProcedure

    Procedure FilterEvents(*Filter, *UserData)
        pFilterEvents(*Filter, *UserData)
    EndProcedure

    Procedure.s GetEventDescription(*Event.SDL_Event)
        Protected *Buffer = AllocateMemory(256)
        Protected Length.l = pGetEventDescription(*Event, *Buffer, 256)
        Protected Result.s = PeekS(*Buffer, -1, #PB_UTF8)
        FreeMemory(*Buffer)
        ProcedureReturn Result
    EndProcedure

    Procedure.i GetWindowFromEvent(*Event.SDL_Event)
        ProcedureReturn pGetWindowFromEvent(*Event)
    EndProcedure
    ;}


    ;{ Public - SDL_free
    Procedure FreeMem(*Pointer)
        pFreeMem(*Pointer)
    EndProcedure
    ;}


    ;{ Public - Keyboard
    Procedure.b HasKeyboard()
        ProcedureReturn pHasKeyboard()
    EndProcedure

    Procedure.b HasScreenKeyboardSupport()
        ProcedureReturn pHasScreenKeyboardSupport()
    EndProcedure

    Procedure.i GetKeyboards(*OutCount)
        ProcedureReturn pGetKeyboards(*OutCount)
    EndProcedure

    Procedure.s GetKeyboardNameForID(InstanceID.l)
        Protected *Cstr = pGetKeyboardNameForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.i GetKeyboardFocus()
        ProcedureReturn pGetKeyboardFocus()
    EndProcedure

    Procedure.i GetKeyboardState(*OutNumKeys)
        ProcedureReturn pGetKeyboardState(*OutNumKeys)
    EndProcedure

    Procedure ResetKeyboard()
        pResetKeyboard()
    EndProcedure

    Procedure.w GetModState()
        ProcedureReturn pGetModState()
    EndProcedure

    Procedure SetModState(ModState.w)
        pSetModState(ModState)
    EndProcedure

    Procedure.l GetKeyFromScancode(Scancode.l, ModState.w, KeyEvent.b)
        ProcedureReturn pGetKeyFromScancode(Scancode, ModState, KeyEvent)
    EndProcedure

    Procedure.l GetScancodeFromKey(Key.l, *OutModState)
        ProcedureReturn pGetScancodeFromKey(Key, *OutModState)
    EndProcedure

    Procedure.b SetScancodeName(Scancode.l, *Name)
        ProcedureReturn pSetScancodeName(Scancode, *Name)
    EndProcedure

    Procedure.s GetScancodeName(Scancode.l)
        Protected *Cstr = pGetScancodeName(Scancode)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetScancodeFromName(Name.s)
        ProcedureReturn pGetScancodeFromName(Name)
    EndProcedure

    Procedure.s GetKeyName(Key.l)
        Protected *Cstr = pGetKeyName(Key)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetKeyFromName(Name.s)
        ProcedureReturn pGetKeyFromName(Name)
    EndProcedure

    Procedure.b StartTextInput(*Window)
        ProcedureReturn pStartTextInput(*Window)
    EndProcedure

    Procedure.b StartTextInputWithProperties(*Window, Props.l)
        ProcedureReturn pStartTextInputWithProperties(*Window, Props)
    EndProcedure

    Procedure.b StopTextInput(*Window)
        ProcedureReturn pStopTextInput(*Window)
    EndProcedure

    Procedure.b TextInputActive(*Window)
        ProcedureReturn pTextInputActive(*Window)
    EndProcedure

    Procedure.b ClearComposition(*Window)
        ProcedureReturn pClearComposition(*Window)
    EndProcedure

    Procedure.b SetTextInputArea(*Window, *Rect.SDL_Rect, Cursor.l)
        ProcedureReturn pSetTextInputArea(*Window, *Rect, Cursor)
    EndProcedure

    Procedure.b GetTextInputArea(*Window, *OutRect.SDL_Rect, *OutCursor)
        ProcedureReturn pGetTextInputArea(*Window, *OutRect, *OutCursor)
    EndProcedure

    Procedure.b ScreenKeyboardShown(*Window)
        ProcedureReturn pScreenKeyboardShown(*Window)
    EndProcedure
    ;}


    ;{ Public - Mouse
    Procedure.b HasMouse()
        ProcedureReturn pHasMouse()
    EndProcedure

    Procedure.i GetMice(*OutCount)
        ProcedureReturn pGetMice(*OutCount)
    EndProcedure

    Procedure.s GetMouseNameForID(InstanceID.l)
        Protected *Cstr = pGetMouseNameForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.i GetMouseFocus()
        ProcedureReturn pGetMouseFocus()
    EndProcedure

    Procedure.l GetMouseState(*OutX, *OutY)
        ProcedureReturn pGetMouseState(*OutX, *OutY)
    EndProcedure

    Procedure.l GetGlobalMouseState(*OutX, *OutY)
        ProcedureReturn pGetGlobalMouseState(*OutX, *OutY)
    EndProcedure

    Procedure.l GetRelativeMouseState(*OutX, *OutY)
        ProcedureReturn pGetRelativeMouseState(*OutX, *OutY)
    EndProcedure

    Procedure WarpMouseInWindow(*Window, X.f, Y.f)
        pWarpMouseInWindow(*Window, X, Y)
    EndProcedure

    Procedure.b WarpMouseGlobal(X.f, Y.f)
        ProcedureReturn pWarpMouseGlobal(X, Y)
    EndProcedure

    Procedure.b CaptureMouse(Enabled.b)
        ProcedureReturn pCaptureMouse(Enabled)
    EndProcedure

    Procedure.b SetWindowRelativeMouseMode(*Window, Enabled.b)
        ProcedureReturn pSetWindowRelativeMouseMode(*Window, Enabled)
    EndProcedure

    Procedure.b GetWindowRelativeMouseMode(*Window)
        ProcedureReturn pGetWindowRelativeMouseMode(*Window)
    EndProcedure

    Procedure.b SetWindowMouseGrab(*Window, Grabbed.b)
        ProcedureReturn pSetWindowMouseGrab(*Window, Grabbed)
    EndProcedure

    Procedure.b GetWindowMouseGrab(*Window)
        ProcedureReturn pGetWindowMouseGrab(*Window)
    EndProcedure

    Procedure.b SetWindowMouseRect(*Window, *Rect.SDL_Rect)
        ProcedureReturn pSetWindowMouseRect(*Window, *Rect)
    EndProcedure

    Procedure.i GetWindowMouseRect(*Window)
        ProcedureReturn pGetWindowMouseRect(*Window)
    EndProcedure

    Procedure.i CreateCursor(*Data, *Mask, W.l, H.l, HotX.l, HotY.l)
        ProcedureReturn pCreateCursor(*Data, *Mask, W, H, HotX, HotY)
    EndProcedure

    Procedure.i CreateColorCursor(*Surface, HotX.l, HotY.l)
        ProcedureReturn pCreateColorCursor(*Surface, HotX, HotY)
    EndProcedure

    Procedure.i CreateAnimatedCursor(*Frames.SDL_CursorFrameInfo, FrameCount.l, HotX.l, HotY.l)
        ProcedureReturn pCreateAnimatedCursor(*Frames, FrameCount, HotX, HotY)
    EndProcedure

    Procedure.i CreateSystemCursor(CursorID.l)
        ProcedureReturn pCreateSystemCursor(CursorID)
    EndProcedure

    Procedure.b SetCursor(*Cursor)
        ProcedureReturn pSetCursor(*Cursor)
    EndProcedure

    Procedure.i GetCursor()
        ProcedureReturn pGetCursor()
    EndProcedure

    Procedure.i GetDefaultCursor()
        ProcedureReturn pGetDefaultCursor()
    EndProcedure

    Procedure DestroyCursor(*Cursor)
        pDestroyCursor(*Cursor)
    EndProcedure

    Procedure.b ShowCursor()
        ProcedureReturn pShowCursor()
    EndProcedure

    Procedure.b HideCursor()
        ProcedureReturn pHideCursor()
    EndProcedure

    Procedure.b CursorVisible()
        ProcedureReturn pCursorVisible()
    EndProcedure

    Procedure.b SetRelativeMouseTransform(*Callback, *UserData)
        ProcedureReturn pSetRelativeMouseTransform(*Callback, *UserData)
    EndProcedure
    ;}


    ;{ Public - Joystick
    Procedure.b HasJoystick()
        ProcedureReturn pHasJoystick()
    EndProcedure

    Procedure.i GetJoysticks(*OutCount)
        ProcedureReturn pGetJoysticks(*OutCount)
    EndProcedure

    Procedure.s GetJoystickNameForID(InstanceID.l)
        Protected *Cstr = pGetJoystickNameForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetJoystickPathForID(InstanceID.l)
        Protected *Cstr = pGetJoystickPathForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetJoystickPlayerIndexForID(InstanceID.l)
        ProcedureReturn pGetJoystickPlayerIndexForID(InstanceID)
    EndProcedure

    Procedure GetJoystickGUIDForID(InstanceID.l, *OutGUID.SDL_GUID)
        pGetJoystickGUIDForID(*OutGUID, InstanceID)
    EndProcedure

    Procedure.w GetJoystickVendorForID(InstanceID.l)
        ProcedureReturn pGetJoystickVendorForID(InstanceID)
    EndProcedure

    Procedure.w GetJoystickProductForID(InstanceID.l)
        ProcedureReturn pGetJoystickProductForID(InstanceID)
    EndProcedure

    Procedure.w GetJoystickProductVersionForID(InstanceID.l)
        ProcedureReturn pGetJoystickProductVersionForID(InstanceID)
    EndProcedure

    Procedure.l GetJoystickTypeForID(InstanceID.l)
        ProcedureReturn pGetJoystickTypeForID(InstanceID)
    EndProcedure

    Procedure.i OpenJoystick(InstanceID.l)
        ProcedureReturn pOpenJoystick(InstanceID)
    EndProcedure

    Procedure.i GetJoystickFromID(InstanceID.l)
        ProcedureReturn pGetJoystickFromID(InstanceID)
    EndProcedure

    Procedure.i GetJoystickFromPlayerIndex(PlayerIndex.l)
        ProcedureReturn pGetJoystickFromPlayerIndex(PlayerIndex)
    EndProcedure

    Procedure.l GetJoystickProperties(*Joystick)
        ProcedureReturn pGetJoystickProperties(*Joystick)
    EndProcedure

    Procedure.l GetJoystickID(*Joystick)
        ProcedureReturn pGetJoystickID(*Joystick)
    EndProcedure

    Procedure.s GetJoystickName(*Joystick)
        Protected *Cstr = pGetJoystickName(*Joystick)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetJoystickPath(*Joystick)
        Protected *Cstr = pGetJoystickPath(*Joystick)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetJoystickPlayerIndex(*Joystick)
        ProcedureReturn pGetJoystickPlayerIndex(*Joystick)
    EndProcedure

    Procedure.b SetJoystickPlayerIndex(*Joystick, PlayerIndex.l)
        ProcedureReturn pSetJoystickPlayerIndex(*Joystick, PlayerIndex)
    EndProcedure

    Procedure GetJoystickGUID(*Joystick, *OutGUID.SDL_GUID)
        pGetJoystickGUID(*OutGUID, *Joystick)
    EndProcedure

    Procedure.w GetJoystickVendor(*Joystick)
        ProcedureReturn pGetJoystickVendor(*Joystick)
    EndProcedure

    Procedure.w GetJoystickProduct(*Joystick)
        ProcedureReturn pGetJoystickProduct(*Joystick)
    EndProcedure

    Procedure.w GetJoystickProductVersion(*Joystick)
        ProcedureReturn pGetJoystickProductVersion(*Joystick)
    EndProcedure

    Procedure.w GetJoystickFirmwareVersion(*Joystick)
        ProcedureReturn pGetJoystickFirmwareVersion(*Joystick)
    EndProcedure

    Procedure.s GetJoystickSerial(*Joystick)
        Protected *Cstr = pGetJoystickSerial(*Joystick)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetJoystickType(*Joystick)
        ProcedureReturn pGetJoystickType(*Joystick)
    EndProcedure

    Procedure.l GetJoystickConnectionState(*Joystick)
        ProcedureReturn pGetJoystickConnectionState(*Joystick)
    EndProcedure

    Procedure.l GetJoystickPowerInfo(*Joystick, *OutPercent)
        ProcedureReturn pGetJoystickPowerInfo(*Joystick, *OutPercent)
    EndProcedure

    Procedure.b JoystickConnected(*Joystick)
        ProcedureReturn pJoystickConnected(*Joystick)
    EndProcedure

    Procedure CloseJoystick(*Joystick)
        pCloseJoystick(*Joystick)
    EndProcedure

    Procedure.l GetNumJoystickAxes(*Joystick)
        ProcedureReturn pGetNumJoystickAxes(*Joystick)
    EndProcedure

    Procedure.l GetNumJoystickBalls(*Joystick)
        ProcedureReturn pGetNumJoystickBalls(*Joystick)
    EndProcedure

    Procedure.l GetNumJoystickButtons(*Joystick)
        ProcedureReturn pGetNumJoystickButtons(*Joystick)
    EndProcedure

    Procedure.l GetNumJoystickHats(*Joystick)
        ProcedureReturn pGetNumJoystickHats(*Joystick)
    EndProcedure

    Procedure.w GetJoystickAxis(*Joystick, Axis.l)
        ProcedureReturn pGetJoystickAxis(*Joystick, Axis)
    EndProcedure

    Procedure.b GetJoystickAxisInitialState(*Joystick, Axis.l, *OutState)
        ProcedureReturn pGetJoystickAxisInitialState(*Joystick, Axis, *OutState)
    EndProcedure

    Procedure.b GetJoystickBall(*Joystick, Ball.l, *OutDx, *OutDy)
        ProcedureReturn pGetJoystickBall(*Joystick, Ball, *OutDx, *OutDy)
    EndProcedure

    Procedure.b GetJoystickButton(*Joystick, Button.l)
        ProcedureReturn pGetJoystickButton(*Joystick, Button)
    EndProcedure

    Procedure.b GetJoystickHat(*Joystick, Hat.l)
        ProcedureReturn pGetJoystickHat(*Joystick, Hat)
    EndProcedure

    Procedure.b RumbleJoystick(*Joystick, LowFreq.w, HighFreq.w, DurationMS.l)
        ProcedureReturn pRumbleJoystick(*Joystick, LowFreq, HighFreq, DurationMS)
    EndProcedure

    Procedure.b RumbleJoystickTriggers(*Joystick, Left.w, Right.w, DurationMS.l)
        ProcedureReturn pRumbleJoystickTriggers(*Joystick, Left, Right, DurationMS)
    EndProcedure

    Procedure.b SetJoystickLED(*Joystick, R.b, G.b, B.b)
        ProcedureReturn pSetJoystickLED(*Joystick, R, G, B)
    EndProcedure

    Procedure.b SendJoystickEffect(*Joystick, *Data, Size.l)
        ProcedureReturn pSendJoystickEffect(*Joystick, *Data, Size)
    EndProcedure

    Procedure UpdateJoysticks()
        pUpdateJoysticks()
    EndProcedure

    Procedure LockJoysticks()
        pLockJoysticks()
    EndProcedure

    Procedure UnlockJoysticks()
        pUnlockJoysticks()
    EndProcedure

    Procedure.b TryLockJoysticks()
        ProcedureReturn pTryLockJoysticks()
    EndProcedure

    Procedure SetJoystickEventsEnabled(Enabled.b)
        pSetJoystickEventsEnabled(Enabled)
    EndProcedure

    Procedure.b JoystickEventsEnabled()
        ProcedureReturn pJoystickEventsEnabled()
    EndProcedure

    Procedure.l AttachVirtualJoystick(*Desc.SDL_VirtualJoystickDesc)
        ProcedureReturn pAttachVirtualJoystick(*Desc)
    EndProcedure

    Procedure.b DetachVirtualJoystick(InstanceID.l)
        ProcedureReturn pDetachVirtualJoystick(InstanceID)
    EndProcedure

    Procedure.b IsJoystickVirtual(InstanceID.l)
        ProcedureReturn pIsJoystickVirtual(InstanceID)
    EndProcedure

    Procedure.b SetJoystickVirtualAxis(*Joystick, Axis.l, Value.w)
        ProcedureReturn pSetJoystickVirtualAxis(*Joystick, Axis, Value)
    EndProcedure

    Procedure.b SetJoystickVirtualBall(*Joystick, Ball.l, XRel.w, YRel.w)
        ProcedureReturn pSetJoystickVirtualBall(*Joystick, Ball, XRel, YRel)
    EndProcedure

    Procedure.b SetJoystickVirtualButton(*Joystick, Button.l, Down.b)
        ProcedureReturn pSetJoystickVirtualButton(*Joystick, Button, Down)
    EndProcedure

    Procedure.b SetJoystickVirtualHat(*Joystick, Hat.l, Value.b)
        ProcedureReturn pSetJoystickVirtualHat(*Joystick, Hat, Value)
    EndProcedure

    Procedure.b SetJoystickVirtualTouchpad(*Joystick, Touchpad.l, Finger.l, Down.b, X.f, Y.f, Pressure.f)
        ProcedureReturn pSetJoystickVirtualTouchpad(*Joystick, Touchpad, Finger, Down, X, Y, Pressure)
    EndProcedure

    Procedure.b SendJoystickVirtualSensorData(*Joystick, SensorType.l, SensorTimestamp.q, *FloatData, NumValues.l)
        ProcedureReturn pSendJoystickVirtualSensorData(*Joystick, SensorType, SensorTimestamp, *FloatData, NumValues)
    EndProcedure
    ;}


    ;{ Public - Gamepad
    Procedure.b HasGamepad()
        ProcedureReturn pHasGamepad()
    EndProcedure

    Procedure.i GetGamepads(*OutCount)
        ProcedureReturn pGetGamepads(*OutCount)
    EndProcedure

    Procedure.b IsGamepad(InstanceID.l)
        ProcedureReturn pIsGamepad(InstanceID)
    EndProcedure

    Procedure.s GetGamepadNameForID(InstanceID.l)
        Protected *Cstr = pGetGamepadNameForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetGamepadPathForID(InstanceID.l)
        Protected *Cstr = pGetGamepadPathForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetGamepadPlayerIndexForID(InstanceID.l)
        ProcedureReturn pGetGamepadPlayerIndexForID(InstanceID)
    EndProcedure

    Procedure GetGamepadGUIDForID(InstanceID.l, *OutGUID.SDL_GUID)
        pGetGamepadGUIDForID(*OutGUID, InstanceID)
    EndProcedure

    Procedure.w GetGamepadVendorForID(InstanceID.l)
        ProcedureReturn pGetGamepadVendorForID(InstanceID)
    EndProcedure

    Procedure.w GetGamepadProductForID(InstanceID.l)
        ProcedureReturn pGetGamepadProductForID(InstanceID)
    EndProcedure

    Procedure.w GetGamepadProductVersionForID(InstanceID.l)
        ProcedureReturn pGetGamepadProductVersionForID(InstanceID)
    EndProcedure

    Procedure.l GetGamepadTypeForID(InstanceID.l)
        ProcedureReturn pGetGamepadTypeForID(InstanceID)
    EndProcedure

    Procedure.l GetRealGamepadTypeForID(InstanceID.l)
        ProcedureReturn pGetRealGamepadTypeForID(InstanceID)
    EndProcedure

    Procedure.s GetGamepadMappingForID(InstanceID.l)
        Protected *Cstr = pGetGamepadMappingForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        Protected Result.s = PeekS(*Cstr, -1, #PB_UTF8)
        pFreeMem(*Cstr)
        ProcedureReturn Result
    EndProcedure

    Procedure.i OpenGamepad(InstanceID.l)
        ProcedureReturn pOpenGamepad(InstanceID)
    EndProcedure

    Procedure.i GetGamepadFromID(InstanceID.l)
        ProcedureReturn pGetGamepadFromID(InstanceID)
    EndProcedure

    Procedure.i GetGamepadFromPlayerIndex(PlayerIndex.l)
        ProcedureReturn pGetGamepadFromPlayerIndex(PlayerIndex)
    EndProcedure

    Procedure.l GetGamepadProperties(*Gamepad)
        ProcedureReturn pGetGamepadProperties(*Gamepad)
    EndProcedure

    Procedure.l GetGamepadID(*Gamepad)
        ProcedureReturn pGetGamepadID(*Gamepad)
    EndProcedure

    Procedure.s GetGamepadName(*Gamepad)
        Protected *Cstr = pGetGamepadName(*Gamepad)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetGamepadPath(*Gamepad)
        Protected *Cstr = pGetGamepadPath(*Gamepad)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetGamepadPlayerIndex(*Gamepad)
        ProcedureReturn pGetGamepadPlayerIndex(*Gamepad)
    EndProcedure

    Procedure.b SetGamepadPlayerIndex(*Gamepad, PlayerIndex.l)
        ProcedureReturn pSetGamepadPlayerIndex(*Gamepad, PlayerIndex)
    EndProcedure

    Procedure.w GetGamepadVendor(*Gamepad)
        ProcedureReturn pGetGamepadVendor(*Gamepad)
    EndProcedure

    Procedure.w GetGamepadProduct(*Gamepad)
        ProcedureReturn pGetGamepadProduct(*Gamepad)
    EndProcedure

    Procedure.w GetGamepadProductVersion(*Gamepad)
        ProcedureReturn pGetGamepadProductVersion(*Gamepad)
    EndProcedure

    Procedure.w GetGamepadFirmwareVersion(*Gamepad)
        ProcedureReturn pGetGamepadFirmwareVersion(*Gamepad)
    EndProcedure

    Procedure.s GetGamepadSerial(*Gamepad)
        Protected *Cstr = pGetGamepadSerial(*Gamepad)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.q GetGamepadSteamHandle(*Gamepad)
        ProcedureReturn pGetGamepadSteamHandle(*Gamepad)
    EndProcedure

    Procedure.l GetGamepadType(*Gamepad)
        ProcedureReturn pGetGamepadType(*Gamepad)
    EndProcedure

    Procedure.l GetRealGamepadType(*Gamepad)
        ProcedureReturn pGetRealGamepadType(*Gamepad)
    EndProcedure

    Procedure.l GetGamepadConnectionState(*Gamepad)
        ProcedureReturn pGetGamepadConnectionState(*Gamepad)
    EndProcedure

    Procedure.l GetGamepadPowerInfo(*Gamepad, *OutPercent)
        ProcedureReturn pGetGamepadPowerInfo(*Gamepad, *OutPercent)
    EndProcedure

    Procedure.b GamepadConnected(*Gamepad)
        ProcedureReturn pGamepadConnected(*Gamepad)
    EndProcedure

    Procedure.i GetGamepadJoystick(*Gamepad)
        ProcedureReturn pGetGamepadJoystick(*Gamepad)
    EndProcedure

    Procedure.s GetGamepadMapping(*Gamepad)
        Protected *Cstr = pGetGamepadMapping(*Gamepad)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        Protected Result.s = PeekS(*Cstr, -1, #PB_UTF8)
        pFreeMem(*Cstr)
        ProcedureReturn Result
    EndProcedure

    Procedure.i GetGamepadBindings(*Gamepad, *OutCount)
        ProcedureReturn pGetGamepadBindings(*Gamepad, *OutCount)
    EndProcedure

    Procedure CloseGamepad(*Gamepad)
        pCloseGamepad(*Gamepad)
    EndProcedure

    Procedure.b GamepadHasAxis(*Gamepad, Axis.l)
        ProcedureReturn pGamepadHasAxis(*Gamepad, Axis)
    EndProcedure

    Procedure.b GamepadHasButton(*Gamepad, Button.l)
        ProcedureReturn pGamepadHasButton(*Gamepad, Button)
    EndProcedure

    Procedure.b GamepadHasCapSense(*Gamepad, CapSenseType.l)
        ProcedureReturn pGamepadHasCapSense(*Gamepad, CapSenseType)
    EndProcedure

    Procedure.b GamepadHasSensor(*Gamepad, SensorType.l)
        ProcedureReturn pGamepadHasSensor(*Gamepad, SensorType)
    EndProcedure

    Procedure.w GetGamepadAxis(*Gamepad, Axis.l)
        ProcedureReturn pGetGamepadAxis(*Gamepad, Axis)
    EndProcedure

    Procedure.b GetGamepadButton(*Gamepad, Button.l)
        ProcedureReturn pGetGamepadButton(*Gamepad, Button)
    EndProcedure

    Procedure.l GetGamepadButtonLabel(*Gamepad, Button.l)
        ProcedureReturn pGetGamepadButtonLabel(*Gamepad, Button)
    EndProcedure

    Procedure.l GetGamepadButtonLabelForType(GamepadType.l, Button.l)
        ProcedureReturn pGetGamepadButtonLabelForType(GamepadType, Button)
    EndProcedure

    Procedure.b GetGamepadCapSense(*Gamepad, CapSenseType.l)
        ProcedureReturn pGetGamepadCapSense(*Gamepad, CapSenseType)
    EndProcedure

    Procedure.l GetNumGamepadTouchpads(*Gamepad)
        ProcedureReturn pGetNumGamepadTouchpads(*Gamepad)
    EndProcedure

    Procedure.l GetNumGamepadTouchpadFingers(*Gamepad, Touchpad.l)
        ProcedureReturn pGetNumGamepadTouchpadFingers(*Gamepad, Touchpad)
    EndProcedure

    Procedure.b GetGamepadTouchpadFinger(*Gamepad, Touchpad.l, Finger.l, *OutDown, *OutX, *OutY, *OutPressure)
        ProcedureReturn pGetGamepadTouchpadFinger(*Gamepad, Touchpad, Finger, *OutDown, *OutX, *OutY, *OutPressure)
    EndProcedure

    Procedure.b SetGamepadSensorEnabled(*Gamepad, SensorType.l, Enabled.b)
        ProcedureReturn pSetGamepadSensorEnabled(*Gamepad, SensorType, Enabled)
    EndProcedure

    Procedure.b GamepadSensorEnabled(*Gamepad, SensorType.l)
        ProcedureReturn pGamepadSensorEnabled(*Gamepad, SensorType)
    EndProcedure

    Procedure.b GetGamepadSensorData(*Gamepad, SensorType.l, *FloatData, NumValues.l)
        ProcedureReturn pGetGamepadSensorData(*Gamepad, SensorType, *FloatData, NumValues)
    EndProcedure

    Procedure.f GetGamepadSensorDataRate(*Gamepad, SensorType.l)
        ProcedureReturn pGetGamepadSensorDataRate(*Gamepad, SensorType)
    EndProcedure

    Procedure.s GetGamepadStringForAxis(Axis.l)
        Protected *Cstr = pGetGamepadStringForAxis(Axis)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetGamepadStringForButton(Button.l)
        Protected *Cstr = pGetGamepadStringForButton(Button)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetGamepadStringForType(GamepadType.l)
        Protected *Cstr = pGetGamepadStringForType(GamepadType)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetGamepadAxisFromString(S.s)
        ProcedureReturn pGetGamepadAxisFromString(S)
    EndProcedure

    Procedure.l GetGamepadButtonFromString(S.s)
        ProcedureReturn pGetGamepadButtonFromString(S)
    EndProcedure

    Procedure.l GetGamepadTypeFromString(S.s)
        ProcedureReturn pGetGamepadTypeFromString(S)
    EndProcedure

    Procedure.s GetGamepadAppleSFSymbolsNameForAxis(*Gamepad, Axis.l)
        Protected *Cstr = pGetGamepadAppleSFSymbolsNameForAxis(*Gamepad, Axis)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetGamepadAppleSFSymbolsNameForButton(*Gamepad, Button.l)
        Protected *Cstr = pGetGamepadAppleSFSymbolsNameForButton(*Gamepad, Button)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.b RumbleGamepad(*Gamepad, LowFreq.w, HighFreq.w, DurationMS.l)
        ProcedureReturn pRumbleGamepad(*Gamepad, LowFreq, HighFreq, DurationMS)
    EndProcedure

    Procedure.b RumbleGamepadTriggers(*Gamepad, Left.w, Right.w, DurationMS.l)
        ProcedureReturn pRumbleGamepadTriggers(*Gamepad, Left, Right, DurationMS)
    EndProcedure

    Procedure.b SetGamepadLED(*Gamepad, R.b, G.b, B.b)
        ProcedureReturn pSetGamepadLED(*Gamepad, R, G, B)
    EndProcedure

    Procedure.b SendGamepadEffect(*Gamepad, *Data, Size.l)
        ProcedureReturn pSendGamepadEffect(*Gamepad, *Data, Size)
    EndProcedure

    Procedure.l AddGamepadMapping(Mapping.s)
        ProcedureReturn pAddGamepadMapping(Mapping)
    EndProcedure

    Procedure.l AddGamepadMappingsFromFile(File.s)
        ProcedureReturn pAddGamepadMappingsFromFile(File)
    EndProcedure

    Procedure.l AddGamepadMappingsFromIO(*IOStream, CloseIO.b)
        ProcedureReturn pAddGamepadMappingsFromIO(*IOStream, CloseIO)
    EndProcedure

    Procedure.b ReloadGamepadMappings()
        ProcedureReturn pReloadGamepadMappings()
    EndProcedure

    Procedure.i GetGamepadMappings(*OutCount)
        ProcedureReturn pGetGamepadMappings(*OutCount)
    EndProcedure

    Procedure.s GetGamepadMappingForGUID(*GUID.SDL_GUID)
        Protected *Cstr = pGetGamepadMappingForGUID(*GUID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        Protected Result.s = PeekS(*Cstr, -1, #PB_UTF8)
        pFreeMem(*Cstr)
        ProcedureReturn Result
    EndProcedure

    Procedure.b SetGamepadMapping(InstanceID.l, Mapping.s)
        ProcedureReturn pSetGamepadMapping(InstanceID, Mapping)
    EndProcedure

    Procedure UpdateGamepads()
        pUpdateGamepads()
    EndProcedure

    Procedure SetGamepadEventsEnabled(Enabled.b)
        pSetGamepadEventsEnabled(Enabled)
    EndProcedure

    Procedure.b GamepadEventsEnabled()
        ProcedureReturn pGamepadEventsEnabled()
    EndProcedure
    ;}


    ;{ Public - Touch
    Procedure.i GetTouchDevices(*OutCount)
        ProcedureReturn pGetTouchDevices(*OutCount)
    EndProcedure

    Procedure.s GetTouchDeviceName(TouchID.q)
        Protected *Cstr = pGetTouchDeviceName(TouchID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetTouchDeviceType(TouchID.q)
        ProcedureReturn pGetTouchDeviceType(TouchID)
    EndProcedure

    Procedure.i GetTouchFingers(TouchID.q, *OutCount)
        ProcedureReturn pGetTouchFingers(TouchID, *OutCount)
    EndProcedure
    ;}


    ;{ Public - Pen
    Procedure.l GetPenDeviceType(PenID.l)
        ProcedureReturn pGetPenDeviceType(PenID)
    EndProcedure
    ;}


    ;{ Public - Sensor
    Procedure.i GetSensors(*OutCount)
        ProcedureReturn pGetSensors(*OutCount)
    EndProcedure

    Procedure.s GetSensorNameForID(InstanceID.l)
        Protected *Cstr = pGetSensorNameForID(InstanceID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetSensorTypeForID(InstanceID.l)
        ProcedureReturn pGetSensorTypeForID(InstanceID)
    EndProcedure

    Procedure.l GetSensorNonPortableTypeForID(InstanceID.l)
        ProcedureReturn pGetSensorNonPortableTypeForID(InstanceID)
    EndProcedure

    Procedure.i OpenSensor(InstanceID.l)
        ProcedureReturn pOpenSensor(InstanceID)
    EndProcedure

    Procedure.i GetSensorFromID(InstanceID.l)
        ProcedureReturn pGetSensorFromID(InstanceID)
    EndProcedure

    Procedure.l GetSensorProperties(*Sensor)
        ProcedureReturn pGetSensorProperties(*Sensor)
    EndProcedure

    Procedure.l GetSensorID(*Sensor)
        ProcedureReturn pGetSensorID(*Sensor)
    EndProcedure

    Procedure.s GetSensorName(*Sensor)
        Protected *Cstr = pGetSensorName(*Sensor)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetSensorType(*Sensor)
        ProcedureReturn pGetSensorType(*Sensor)
    EndProcedure

    Procedure.l GetSensorNonPortableType(*Sensor)
        ProcedureReturn pGetSensorNonPortableType(*Sensor)
    EndProcedure

    Procedure.b GetSensorData(*Sensor, *FloatData, NumValues.l)
        ProcedureReturn pGetSensorData(*Sensor, *FloatData, NumValues)
    EndProcedure

    Procedure CloseSensor(*Sensor)
        pCloseSensor(*Sensor)
    EndProcedure

    Procedure UpdateSensors()
        pUpdateSensors()
    EndProcedure
    ;}
EndModule
