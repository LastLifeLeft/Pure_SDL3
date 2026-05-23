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
EndModule
