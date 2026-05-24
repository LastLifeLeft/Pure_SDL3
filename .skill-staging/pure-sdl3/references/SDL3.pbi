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
;     - Video (P1)      SDL_video.h    (Phase 1: window mgmt + display info + surface paint)
;     - Renderer (P2)   SDL_render.h   (Phase 2: hardware-accelerated 2D + textures)
;     - GPU (P3A)       SDL_gpu.h      (Phase 3A: device + swapchain + render pass clear)
;     - GPU (P3B)       SDL_gpu.h      (Phase 3B: shaders + pipeline + buffers + draw)
;     - GPU (P3D)       SDL_gpu.h      (Phase 3D: uniforms + compute pipelines)
;     - GPU (P3C)       SDL_gpu.h      (Phase 3C: textures + samplers + indexed draw)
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

    ;{ FColor (SDL_pixels.h - normalized-float RGBA, used by GPU clear color)
    Structure SDL_FColor Align #PB_Structure_AlignC
        r.f
        g.f
        b.f
        a.f
    EndStructure
    ;}

    ;{ GPU shader format flags (SDL_gpu.h - SDL_GPUShaderFormat bitfield, passed to CreateGPUDevice)
    #SDL_GPU_SHADERFORMAT_INVALID = 0
    #SDL_GPU_SHADERFORMAT_PRIVATE = $00000001
    #SDL_GPU_SHADERFORMAT_SPIRV   = $00000002   ; SPIR-V for Vulkan
    #SDL_GPU_SHADERFORMAT_DXBC    = $00000004   ; DXBC SM5_1 for D3D12
    #SDL_GPU_SHADERFORMAT_DXIL    = $00000008   ; DXIL SM6_0 for D3D12
    #SDL_GPU_SHADERFORMAT_MSL     = $00000010   ; MSL for Metal
    ; Convenience: "tell SDL we can provide any format" - lets it pick the best driver
    #SDL_GPU_SHADERFORMAT_ANY     = $0000001F
    ;}

    ;{ GPU load/store ops (SDL_gpu.h - controlling render-pass attachment behavior)
    #SDL_GPU_LOADOP_LOAD       = 0   ; preserve previous contents
    #SDL_GPU_LOADOP_CLEAR      = 1   ; clear to a specified color/value
    #SDL_GPU_LOADOP_DONT_CARE  = 2   ; contents undefined at pass start

    #SDL_GPU_STOREOP_STORE              = 0   ; write results to memory
    #SDL_GPU_STOREOP_DONT_CARE          = 1   ; discard results
    #SDL_GPU_STOREOP_RESOLVE            = 2   ; resolve multisample, discard MS texture
    #SDL_GPU_STOREOP_RESOLVE_AND_STORE  = 3
    ;}

    ;{ GPU present + swapchain composition (SDL_gpu.h)
    #SDL_GPU_PRESENTMODE_VSYNC     = 0
    #SDL_GPU_PRESENTMODE_IMMEDIATE = 1
    #SDL_GPU_PRESENTMODE_MAILBOX   = 2

    #SDL_GPU_SWAPCHAINCOMPOSITION_SDR                 = 0
    #SDL_GPU_SWAPCHAINCOMPOSITION_SDR_LINEAR          = 1
    #SDL_GPU_SWAPCHAINCOMPOSITION_HDR_EXTENDED_LINEAR = 2
    #SDL_GPU_SWAPCHAINCOMPOSITION_HDR10_ST2084        = 3
    ;}

    ;{ GPU enums - Phase 3B (SDL_gpu.h)
    #SDL_GPU_SHADERSTAGE_VERTEX   = 0
    #SDL_GPU_SHADERSTAGE_FRAGMENT = 1

    #SDL_GPU_PRIMITIVETYPE_TRIANGLELIST  = 0
    #SDL_GPU_PRIMITIVETYPE_TRIANGLESTRIP = 1
    #SDL_GPU_PRIMITIVETYPE_LINELIST      = 2
    #SDL_GPU_PRIMITIVETYPE_LINESTRIP     = 3
    #SDL_GPU_PRIMITIVETYPE_POINTLIST     = 4

    #SDL_GPU_FILLMODE_FILL = 0
    #SDL_GPU_FILLMODE_LINE = 1

    #SDL_GPU_CULLMODE_NONE  = 0
    #SDL_GPU_CULLMODE_FRONT = 1
    #SDL_GPU_CULLMODE_BACK  = 2

    #SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE = 0
    #SDL_GPU_FRONTFACE_CLOCKWISE         = 1

    #SDL_GPU_BLENDFACTOR_INVALID                   = 0
    #SDL_GPU_BLENDFACTOR_ZERO                      = 1
    #SDL_GPU_BLENDFACTOR_ONE                       = 2
    #SDL_GPU_BLENDFACTOR_SRC_COLOR                 = 3
    #SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_COLOR       = 4
    #SDL_GPU_BLENDFACTOR_DST_COLOR                 = 5
    #SDL_GPU_BLENDFACTOR_ONE_MINUS_DST_COLOR       = 6
    #SDL_GPU_BLENDFACTOR_SRC_ALPHA                 = 7
    #SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA       = 8
    #SDL_GPU_BLENDFACTOR_DST_ALPHA                 = 9
    #SDL_GPU_BLENDFACTOR_ONE_MINUS_DST_ALPHA       = 10
    #SDL_GPU_BLENDFACTOR_CONSTANT_COLOR            = 11
    #SDL_GPU_BLENDFACTOR_ONE_MINUS_CONSTANT_COLOR  = 12
    #SDL_GPU_BLENDFACTOR_SRC_ALPHA_SATURATE        = 13

    #SDL_GPU_BLENDOP_INVALID          = 0
    #SDL_GPU_BLENDOP_ADD              = 1
    #SDL_GPU_BLENDOP_SUBTRACT         = 2
    #SDL_GPU_BLENDOP_REVERSE_SUBTRACT = 3
    #SDL_GPU_BLENDOP_MIN              = 4
    #SDL_GPU_BLENDOP_MAX              = 5

    ; SDL_GPUColorComponentFlags - Uint8 bitfield
    #SDL_GPU_COLORCOMPONENT_R = $01
    #SDL_GPU_COLORCOMPONENT_G = $02
    #SDL_GPU_COLORCOMPONENT_B = $04
    #SDL_GPU_COLORCOMPONENT_A = $08

    #SDL_GPU_VERTEXELEMENTFORMAT_INVALID      = 0
    #SDL_GPU_VERTEXELEMENTFORMAT_INT          = 1
    #SDL_GPU_VERTEXELEMENTFORMAT_INT2         = 2
    #SDL_GPU_VERTEXELEMENTFORMAT_INT3         = 3
    #SDL_GPU_VERTEXELEMENTFORMAT_INT4         = 4
    #SDL_GPU_VERTEXELEMENTFORMAT_UINT         = 5
    #SDL_GPU_VERTEXELEMENTFORMAT_UINT2        = 6
    #SDL_GPU_VERTEXELEMENTFORMAT_UINT3        = 7
    #SDL_GPU_VERTEXELEMENTFORMAT_UINT4        = 8
    #SDL_GPU_VERTEXELEMENTFORMAT_FLOAT        = 9
    #SDL_GPU_VERTEXELEMENTFORMAT_FLOAT2       = 10
    #SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3       = 11
    #SDL_GPU_VERTEXELEMENTFORMAT_FLOAT4       = 12
    #SDL_GPU_VERTEXELEMENTFORMAT_BYTE2        = 13
    #SDL_GPU_VERTEXELEMENTFORMAT_BYTE4        = 14
    #SDL_GPU_VERTEXELEMENTFORMAT_UBYTE2       = 15
    #SDL_GPU_VERTEXELEMENTFORMAT_UBYTE4       = 16
    #SDL_GPU_VERTEXELEMENTFORMAT_BYTE2_NORM   = 17
    #SDL_GPU_VERTEXELEMENTFORMAT_BYTE4_NORM   = 18
    #SDL_GPU_VERTEXELEMENTFORMAT_UBYTE2_NORM  = 19
    #SDL_GPU_VERTEXELEMENTFORMAT_UBYTE4_NORM  = 20
    #SDL_GPU_VERTEXELEMENTFORMAT_SHORT2       = 21
    #SDL_GPU_VERTEXELEMENTFORMAT_SHORT4       = 22
    #SDL_GPU_VERTEXELEMENTFORMAT_USHORT2      = 23
    #SDL_GPU_VERTEXELEMENTFORMAT_USHORT4      = 24
    #SDL_GPU_VERTEXELEMENTFORMAT_SHORT2_NORM  = 25
    #SDL_GPU_VERTEXELEMENTFORMAT_SHORT4_NORM  = 26
    #SDL_GPU_VERTEXELEMENTFORMAT_USHORT2_NORM = 27
    #SDL_GPU_VERTEXELEMENTFORMAT_USHORT4_NORM = 28
    #SDL_GPU_VERTEXELEMENTFORMAT_HALF2        = 29
    #SDL_GPU_VERTEXELEMENTFORMAT_HALF4        = 30

    #SDL_GPU_VERTEXINPUTRATE_VERTEX   = 0
    #SDL_GPU_VERTEXINPUTRATE_INSTANCE = 1

    ; SDL_GPUBufferUsageFlags - Uint32 bitfield
    #SDL_GPU_BUFFERUSAGE_VERTEX                 = $01
    #SDL_GPU_BUFFERUSAGE_INDEX                  = $02
    #SDL_GPU_BUFFERUSAGE_INDIRECT               = $04
    #SDL_GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ  = $08
    #SDL_GPU_BUFFERUSAGE_COMPUTE_STORAGE_READ   = $10
    #SDL_GPU_BUFFERUSAGE_COMPUTE_STORAGE_WRITE  = $20

    #SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD   = 0
    #SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD = 1

    #SDL_GPU_SAMPLECOUNT_1 = 0
    #SDL_GPU_SAMPLECOUNT_2 = 1
    #SDL_GPU_SAMPLECOUNT_4 = 2
    #SDL_GPU_SAMPLECOUNT_8 = 3

    #SDL_GPU_COMPAREOP_INVALID          = 0
    #SDL_GPU_COMPAREOP_NEVER            = 1
    #SDL_GPU_COMPAREOP_LESS             = 2
    #SDL_GPU_COMPAREOP_EQUAL            = 3
    #SDL_GPU_COMPAREOP_LESS_OR_EQUAL    = 4
    #SDL_GPU_COMPAREOP_GREATER          = 5
    #SDL_GPU_COMPAREOP_NOT_EQUAL        = 6
    #SDL_GPU_COMPAREOP_GREATER_OR_EQUAL = 7
    #SDL_GPU_COMPAREOP_ALWAYS           = 8

    #SDL_GPU_STENCILOP_INVALID              = 0
    #SDL_GPU_STENCILOP_KEEP                 = 1
    #SDL_GPU_STENCILOP_ZERO                 = 2
    #SDL_GPU_STENCILOP_REPLACE              = 3
    #SDL_GPU_STENCILOP_INCREMENT_AND_CLAMP  = 4
    #SDL_GPU_STENCILOP_DECREMENT_AND_CLAMP  = 5
    #SDL_GPU_STENCILOP_INVERT               = 6
    #SDL_GPU_STENCILOP_INCREMENT_AND_WRAP   = 7
    #SDL_GPU_STENCILOP_DECREMENT_AND_WRAP   = 8

    ; SDL_GPUTextureFormat - complete enum (105 entries) from SDL_gpu.h.
    #SDL_GPU_TEXTUREFORMAT_INVALID                = 0
    ; Unsigned normalized float color formats
    #SDL_GPU_TEXTUREFORMAT_A8_UNORM               = 1
    #SDL_GPU_TEXTUREFORMAT_R8_UNORM               = 2
    #SDL_GPU_TEXTUREFORMAT_R8G8_UNORM             = 3
    #SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM         = 4
    #SDL_GPU_TEXTUREFORMAT_R16_UNORM              = 5
    #SDL_GPU_TEXTUREFORMAT_R16G16_UNORM           = 6
    #SDL_GPU_TEXTUREFORMAT_R16G16B16A16_UNORM     = 7
    #SDL_GPU_TEXTUREFORMAT_R10G10B10A2_UNORM      = 8
    #SDL_GPU_TEXTUREFORMAT_B5G6R5_UNORM           = 9
    #SDL_GPU_TEXTUREFORMAT_B5G5R5A1_UNORM         = 10
    #SDL_GPU_TEXTUREFORMAT_B4G4R4A4_UNORM         = 11
    #SDL_GPU_TEXTUREFORMAT_B8G8R8A8_UNORM         = 12
    ; Compressed unsigned normalized float color formats
    #SDL_GPU_TEXTUREFORMAT_BC1_RGBA_UNORM         = 13
    #SDL_GPU_TEXTUREFORMAT_BC2_RGBA_UNORM         = 14
    #SDL_GPU_TEXTUREFORMAT_BC3_RGBA_UNORM         = 15
    #SDL_GPU_TEXTUREFORMAT_BC4_R_UNORM            = 16
    #SDL_GPU_TEXTUREFORMAT_BC5_RG_UNORM           = 17
    #SDL_GPU_TEXTUREFORMAT_BC7_RGBA_UNORM         = 18
    ; Compressed signed float color formats
    #SDL_GPU_TEXTUREFORMAT_BC6H_RGB_FLOAT         = 19
    #SDL_GPU_TEXTUREFORMAT_BC6H_RGB_UFLOAT        = 20
    ; Signed normalized float color formats
    #SDL_GPU_TEXTUREFORMAT_R8_SNORM               = 21
    #SDL_GPU_TEXTUREFORMAT_R8G8_SNORM             = 22
    #SDL_GPU_TEXTUREFORMAT_R8G8B8A8_SNORM         = 23
    #SDL_GPU_TEXTUREFORMAT_R16_SNORM              = 24
    #SDL_GPU_TEXTUREFORMAT_R16G16_SNORM           = 25
    #SDL_GPU_TEXTUREFORMAT_R16G16B16A16_SNORM     = 26
    ; Signed float color formats
    #SDL_GPU_TEXTUREFORMAT_R16_FLOAT              = 27
    #SDL_GPU_TEXTUREFORMAT_R16G16_FLOAT           = 28
    #SDL_GPU_TEXTUREFORMAT_R16G16B16A16_FLOAT     = 29
    #SDL_GPU_TEXTUREFORMAT_R32_FLOAT              = 30
    #SDL_GPU_TEXTUREFORMAT_R32G32_FLOAT           = 31
    #SDL_GPU_TEXTUREFORMAT_R32G32B32A32_FLOAT     = 32
    ; Unsigned float color formats
    #SDL_GPU_TEXTUREFORMAT_R11G11B10_UFLOAT       = 33
    ; Unsigned integer color formats
    #SDL_GPU_TEXTUREFORMAT_R8_UINT                = 34
    #SDL_GPU_TEXTUREFORMAT_R8G8_UINT              = 35
    #SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UINT          = 36
    #SDL_GPU_TEXTUREFORMAT_R16_UINT               = 37
    #SDL_GPU_TEXTUREFORMAT_R16G16_UINT            = 38
    #SDL_GPU_TEXTUREFORMAT_R16G16B16A16_UINT      = 39
    #SDL_GPU_TEXTUREFORMAT_R32_UINT               = 40
    #SDL_GPU_TEXTUREFORMAT_R32G32_UINT            = 41
    #SDL_GPU_TEXTUREFORMAT_R32G32B32A32_UINT      = 42
    ; Signed integer color formats
    #SDL_GPU_TEXTUREFORMAT_R8_INT                 = 43
    #SDL_GPU_TEXTUREFORMAT_R8G8_INT               = 44
    #SDL_GPU_TEXTUREFORMAT_R8G8B8A8_INT           = 45
    #SDL_GPU_TEXTUREFORMAT_R16_INT                = 46
    #SDL_GPU_TEXTUREFORMAT_R16G16_INT             = 47
    #SDL_GPU_TEXTUREFORMAT_R16G16B16A16_INT       = 48
    #SDL_GPU_TEXTUREFORMAT_R32_INT                = 49
    #SDL_GPU_TEXTUREFORMAT_R32G32_INT             = 50
    #SDL_GPU_TEXTUREFORMAT_R32G32B32A32_INT       = 51
    ; SRGB unsigned normalized color formats
    #SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM_SRGB    = 52
    #SDL_GPU_TEXTUREFORMAT_B8G8R8A8_UNORM_SRGB    = 53
    ; Compressed SRGB unsigned normalized color formats
    #SDL_GPU_TEXTUREFORMAT_BC1_RGBA_UNORM_SRGB    = 54
    #SDL_GPU_TEXTUREFORMAT_BC2_RGBA_UNORM_SRGB    = 55
    #SDL_GPU_TEXTUREFORMAT_BC3_RGBA_UNORM_SRGB    = 56
    #SDL_GPU_TEXTUREFORMAT_BC7_RGBA_UNORM_SRGB    = 57
    ; Depth formats
    #SDL_GPU_TEXTUREFORMAT_D16_UNORM              = 58
    #SDL_GPU_TEXTUREFORMAT_D24_UNORM              = 59
    #SDL_GPU_TEXTUREFORMAT_D32_FLOAT              = 60
    #SDL_GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT      = 61
    #SDL_GPU_TEXTUREFORMAT_D32_FLOAT_S8_UINT      = 62
    ; Compressed ASTC normalized float color formats
    #SDL_GPU_TEXTUREFORMAT_ASTC_4x4_UNORM         = 63
    #SDL_GPU_TEXTUREFORMAT_ASTC_5x4_UNORM         = 64
    #SDL_GPU_TEXTUREFORMAT_ASTC_5x5_UNORM         = 65
    #SDL_GPU_TEXTUREFORMAT_ASTC_6x5_UNORM         = 66
    #SDL_GPU_TEXTUREFORMAT_ASTC_6x6_UNORM         = 67
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x5_UNORM         = 68
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x6_UNORM         = 69
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x8_UNORM         = 70
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x5_UNORM        = 71
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x6_UNORM        = 72
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x8_UNORM        = 73
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x10_UNORM       = 74
    #SDL_GPU_TEXTUREFORMAT_ASTC_12x10_UNORM       = 75
    #SDL_GPU_TEXTUREFORMAT_ASTC_12x12_UNORM       = 76
    ; Compressed SRGB ASTC normalized float color formats
    #SDL_GPU_TEXTUREFORMAT_ASTC_4x4_UNORM_SRGB    = 77
    #SDL_GPU_TEXTUREFORMAT_ASTC_5x4_UNORM_SRGB    = 78
    #SDL_GPU_TEXTUREFORMAT_ASTC_5x5_UNORM_SRGB    = 79
    #SDL_GPU_TEXTUREFORMAT_ASTC_6x5_UNORM_SRGB    = 80
    #SDL_GPU_TEXTUREFORMAT_ASTC_6x6_UNORM_SRGB    = 81
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x5_UNORM_SRGB    = 82
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x6_UNORM_SRGB    = 83
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x8_UNORM_SRGB    = 84
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x5_UNORM_SRGB   = 85
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x6_UNORM_SRGB   = 86
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x8_UNORM_SRGB   = 87
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x10_UNORM_SRGB  = 88
    #SDL_GPU_TEXTUREFORMAT_ASTC_12x10_UNORM_SRGB  = 89
    #SDL_GPU_TEXTUREFORMAT_ASTC_12x12_UNORM_SRGB  = 90
    ; Compressed ASTC signed float color formats
    #SDL_GPU_TEXTUREFORMAT_ASTC_4x4_FLOAT         = 91
    #SDL_GPU_TEXTUREFORMAT_ASTC_5x4_FLOAT         = 92
    #SDL_GPU_TEXTUREFORMAT_ASTC_5x5_FLOAT         = 93
    #SDL_GPU_TEXTUREFORMAT_ASTC_6x5_FLOAT         = 94
    #SDL_GPU_TEXTUREFORMAT_ASTC_6x6_FLOAT         = 95
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x5_FLOAT         = 96
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x6_FLOAT         = 97
    #SDL_GPU_TEXTUREFORMAT_ASTC_8x8_FLOAT         = 98
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x5_FLOAT        = 99
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x6_FLOAT        = 100
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x8_FLOAT        = 101
    #SDL_GPU_TEXTUREFORMAT_ASTC_10x10_FLOAT       = 102
    #SDL_GPU_TEXTUREFORMAT_ASTC_12x10_FLOAT       = 103
    #SDL_GPU_TEXTUREFORMAT_ASTC_12x12_FLOAT       = 104
    ;}

    ;{ GPU render pass / viewport structs (SDL_gpu.h)
    ; The opaque types SDL_GPUDevice, SDL_GPUCommandBuffer, SDL_GPUTexture, SDL_GPUFence,
    ; SDL_GPURenderPass are handled as raw pointers - no struct needed in PB.

    Structure SDL_GPUColorTargetInfo Align #PB_Structure_AlignC
        *texture                  ; SDL_GPUTexture *
        mip_level.l               ; Uint32
        layer_or_depth_plane.l    ; Uint32
        clear_color.SDL_FColor    ; 16 bytes
        load_op.l                 ; SDL_GPULoadOp
        store_op.l                ; SDL_GPUStoreOp
        *resolve_texture          ; SDL_GPUTexture *
        resolve_mip_level.l
        resolve_layer.l
        cycle.b
        cycle_resolve_texture.b
        padding1.b
        padding2.b
    EndStructure

    Structure SDL_GPUDepthStencilTargetInfo Align #PB_Structure_AlignC
        *texture                  ; SDL_GPUTexture *
        clear_depth.f
        load_op.l                 ; SDL_GPULoadOp
        store_op.l                ; SDL_GPUStoreOp
        stencil_load_op.l         ; SDL_GPULoadOp
        stencil_store_op.l        ; SDL_GPUStoreOp
        cycle.b
        clear_stencil.b           ; Uint8 (used when stencil_load_op = CLEAR)
        padding1.b
        padding2.b
    EndStructure

    Structure SDL_GPUViewport Align #PB_Structure_AlignC
        x.f
        y.f
        w.f
        h.f
        min_depth.f
        max_depth.f
    EndStructure
    ;}

    ;{ GPU Phase 3B structs - leaves first, aggregates last
    Structure SDL_GPUShaderCreateInfo Align #PB_Structure_AlignC
        code_size.i        ; size_t
        *code              ; const Uint8 *
        *entrypoint        ; const char * (UTF-8 cstr; lifetime must outlive the call)
        format.l           ; SDL_GPUShaderFormat
        stage.l            ; SDL_GPUShaderStage
        num_samplers.l
        num_storage_textures.l
        num_storage_buffers.l
        num_uniform_buffers.l
        props.l            ; SDL_PropertiesID
    EndStructure

    Structure SDL_GPUVertexBufferDescription Align #PB_Structure_AlignC
        slot.l
        pitch.l
        input_rate.l       ; SDL_GPUVertexInputRate
        instance_step_rate.l
    EndStructure

    Structure SDL_GPUVertexAttribute Align #PB_Structure_AlignC
        location.l
        buffer_slot.l
        format.l           ; SDL_GPUVertexElementFormat
        offset.l
    EndStructure

    Structure SDL_GPUVertexInputState Align #PB_Structure_AlignC
        *vertex_buffer_descriptions     ; const SDL_GPUVertexBufferDescription *
        num_vertex_buffers.l
        *vertex_attributes              ; const SDL_GPUVertexAttribute *
        num_vertex_attributes.l
    EndStructure

    Structure SDL_GPURasterizerState Align #PB_Structure_AlignC
        fill_mode.l            ; SDL_GPUFillMode
        cull_mode.l            ; SDL_GPUCullMode
        front_face.l           ; SDL_GPUFrontFace
        depth_bias_constant_factor.f
        depth_bias_clamp.f
        depth_bias_slope_factor.f
        enable_depth_bias.b
        enable_depth_clip.b
        padding1.b
        padding2.b
    EndStructure

    Structure SDL_GPUMultisampleState Align #PB_Structure_AlignC
        sample_count.l         ; SDL_GPUSampleCount
        sample_mask.l          ; reserved (must be 0)
        enable_mask.b          ; reserved (must be false)
        enable_alpha_to_coverage.b
        padding2.b
        padding3.b
    EndStructure

    Structure SDL_GPUStencilOpState Align #PB_Structure_AlignC
        fail_op.l              ; SDL_GPUStencilOp
        pass_op.l
        depth_fail_op.l
        compare_op.l           ; SDL_GPUCompareOp
    EndStructure

    Structure SDL_GPUDepthStencilState Align #PB_Structure_AlignC
        compare_op.l                              ; SDL_GPUCompareOp
        back_stencil_state.SDL_GPUStencilOpState  ; 16 bytes
        front_stencil_state.SDL_GPUStencilOpState ; 16 bytes
        compare_mask.b
        write_mask.b
        enable_depth_test.b
        enable_depth_write.b
        enable_stencil_test.b
        padding1.b
        padding2.b
        padding3.b
    EndStructure

    Structure SDL_GPUColorTargetBlendState Align #PB_Structure_AlignC
        src_color_blendfactor.l
        dst_color_blendfactor.l
        color_blend_op.l
        src_alpha_blendfactor.l
        dst_alpha_blendfactor.l
        alpha_blend_op.l
        color_write_mask.b      ; SDL_GPUColorComponentFlags (Uint8 bitfield)
        enable_blend.b
        enable_color_write_mask.b
        padding1.b
        padding2.b              ; C struct has BOTH padding1 and padding2 (5 byte fields)
    EndStructure

    Structure SDL_GPUColorTargetDescription Align #PB_Structure_AlignC
        format.l                                   ; SDL_GPUTextureFormat
        blend_state.SDL_GPUColorTargetBlendState   ; embedded by value
    EndStructure

    Structure SDL_GPUGraphicsPipelineTargetInfo Align #PB_Structure_AlignC
        *color_target_descriptions     ; const SDL_GPUColorTargetDescription *
        num_color_targets.l
        depth_stencil_format.l         ; SDL_GPUTextureFormat (ignored if has_depth_stencil_target = false)
        has_depth_stencil_target.b
        padding1.b
        padding2.b
        padding3.b
    EndStructure

    Structure SDL_GPUGraphicsPipelineCreateInfo Align #PB_Structure_AlignC
        *vertex_shader                                ; SDL_GPUShader *
        *fragment_shader                              ; SDL_GPUShader *
        vertex_input_state.SDL_GPUVertexInputState    ; 32 bytes
        primitive_type.l                              ; SDL_GPUPrimitiveType
        rasterizer_state.SDL_GPURasterizerState
        multisample_state.SDL_GPUMultisampleState
        depth_stencil_state.SDL_GPUDepthStencilState
        target_info.SDL_GPUGraphicsPipelineTargetInfo
        props.l                                       ; SDL_PropertiesID
    EndStructure

    Structure SDL_GPUBufferCreateInfo Align #PB_Structure_AlignC
        usage.l            ; SDL_GPUBufferUsageFlags (Uint32 bitfield)
        size.l             ; Uint32
        props.l            ; SDL_PropertiesID
    EndStructure

    Structure SDL_GPUTransferBufferCreateInfo Align #PB_Structure_AlignC
        usage.l            ; SDL_GPUTransferBufferUsage
        size.l
        props.l
    EndStructure

    Structure SDL_GPUBufferBinding Align #PB_Structure_AlignC
        *buffer            ; SDL_GPUBuffer *
        offset.l
    EndStructure

    Structure SDL_GPUBufferLocation Align #PB_Structure_AlignC
        *buffer
        offset.l
    EndStructure

    Structure SDL_GPUTransferBufferLocation Align #PB_Structure_AlignC
        *transfer_buffer
        offset.l
    EndStructure

    Structure SDL_GPUBufferRegion Align #PB_Structure_AlignC
        *buffer
        offset.l
        size.l
    EndStructure
    ;}

    ;{ GPU Phase 3C enums (SDL_gpu.h - textures, samplers, indexed draw)
    #SDL_GPU_TEXTURETYPE_2D         = 0
    #SDL_GPU_TEXTURETYPE_2D_ARRAY   = 1
    #SDL_GPU_TEXTURETYPE_3D         = 2
    #SDL_GPU_TEXTURETYPE_CUBE       = 3
    #SDL_GPU_TEXTURETYPE_CUBE_ARRAY = 4

    ; SDL_GPUTextureUsageFlags - Uint32 bitfield
    #SDL_GPU_TEXTUREUSAGE_SAMPLER                                = $01
    #SDL_GPU_TEXTUREUSAGE_COLOR_TARGET                           = $02
    #SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET                   = $04
    #SDL_GPU_TEXTUREUSAGE_GRAPHICS_STORAGE_READ                  = $08
    #SDL_GPU_TEXTUREUSAGE_COMPUTE_STORAGE_READ                   = $10
    #SDL_GPU_TEXTUREUSAGE_COMPUTE_STORAGE_WRITE                  = $20

    #SDL_GPU_SAMPLERADDRESSMODE_REPEAT          = 0
    #SDL_GPU_SAMPLERADDRESSMODE_MIRRORED_REPEAT = 1
    #SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE   = 2

    #SDL_GPU_FILTER_NEAREST = 0
    #SDL_GPU_FILTER_LINEAR  = 1

    #SDL_GPU_SAMPLERMIPMAPMODE_NEAREST = 0
    #SDL_GPU_SAMPLERMIPMAPMODE_LINEAR  = 1

    #SDL_GPU_CUBEMAPFACE_POSITIVEX = 0
    #SDL_GPU_CUBEMAPFACE_NEGATIVEX = 1
    #SDL_GPU_CUBEMAPFACE_POSITIVEY = 2
    #SDL_GPU_CUBEMAPFACE_NEGATIVEY = 3
    #SDL_GPU_CUBEMAPFACE_POSITIVEZ = 4
    #SDL_GPU_CUBEMAPFACE_NEGATIVEZ = 5

    #SDL_GPU_INDEXELEMENTSIZE_16BIT = 0
    #SDL_GPU_INDEXELEMENTSIZE_32BIT = 1
    ;}

    ;{ GPU Phase 3C structs (SDL_gpu.h)
    Structure SDL_GPUTextureCreateInfo Align #PB_Structure_AlignC
        type.l                ; SDL_GPUTextureType
        format.l              ; SDL_GPUTextureFormat
        usage.l               ; SDL_GPUTextureUsageFlags
        width.l
        height.l
        layer_count_or_depth.l
        num_levels.l          ; mip levels
        sample_count.l        ; SDL_GPUSampleCount (only matters for render targets)
        props.l
    EndStructure

    Structure SDL_GPUSamplerCreateInfo Align #PB_Structure_AlignC
        min_filter.l          ; SDL_GPUFilter
        mag_filter.l          ; SDL_GPUFilter
        mipmap_mode.l         ; SDL_GPUSamplerMipmapMode
        address_mode_u.l      ; SDL_GPUSamplerAddressMode
        address_mode_v.l
        address_mode_w.l
        mip_lod_bias.f
        max_anisotropy.f
        compare_op.l          ; SDL_GPUCompareOp (used if enable_compare)
        min_lod.f
        max_lod.f
        enable_anisotropy.b
        enable_compare.b
        padding1.b
        padding2.b
        props.l
    EndStructure

    Structure SDL_GPUTextureTransferInfo Align #PB_Structure_AlignC
        *transfer_buffer
        offset.l
        pixels_per_row.l      ; tight = width
        rows_per_layer.l      ; tight = height
    EndStructure

    Structure SDL_GPUTextureRegion Align #PB_Structure_AlignC
        *texture
        mip_level.l
        layer.l
        x.l : y.l : z.l
        w.l : h.l : d.l
    EndStructure

    Structure SDL_GPUTextureLocation Align #PB_Structure_AlignC
        *texture
        mip_level.l
        layer.l
        x.l : y.l : z.l
    EndStructure

    Structure SDL_GPUTextureSamplerBinding Align #PB_Structure_AlignC
        *texture
        *sampler
    EndStructure

    ; Indirect-draw arg records - the GPU reads an array of these out of a
    ; storage buffer. first_instance is also called "base_instance" elsewhere.
    Structure SDL_GPUIndirectDrawCommand Align #PB_Structure_AlignC
        num_vertices.l
        num_instances.l
        first_vertex.l
        first_instance.l
    EndStructure

    Structure SDL_GPUIndexedIndirectDrawCommand Align #PB_Structure_AlignC
        num_indices.l
        num_instances.l
        first_index.l
        vertex_offset.l       ; Sint32 (signed - lets you point into a base vertex slice)
        first_instance.l
    EndStructure

    Structure SDL_GPUIndirectDispatchCommand Align #PB_Structure_AlignC
        groupcount_x.l
        groupcount_y.l
        groupcount_z.l
    EndStructure

    Structure SDL_GPUBlitRegion Align #PB_Structure_AlignC
        *texture
        mip_level.l
        layer_or_depth_plane.l
        x.l : y.l
        w.l : h.l
    EndStructure

    Structure SDL_GPUBlitInfo Align #PB_Structure_AlignC
        source.SDL_GPUBlitRegion        ; 32 bytes
        destination.SDL_GPUBlitRegion   ; 32 bytes
        load_op.l                       ; SDL_GPULoadOp
        clear_color.SDL_FColor          ; 16 bytes
        flip_mode.l                     ; SDL_FlipMode
        filter.l                        ; SDL_GPUFilter
        cycle.b
        padding1.b
        padding2.b
        padding3.b
    EndStructure
    ;}

    ;{ GPU Phase 3D structs (SDL_gpu.h - compute pipelines)
    Structure SDL_GPUComputePipelineCreateInfo Align #PB_Structure_AlignC
        code_size.i                       ; size_t
        *code                             ; const Uint8 *
        *entrypoint                       ; const char *
        format.l                          ; SDL_GPUShaderFormat
        num_samplers.l
        num_readonly_storage_textures.l
        num_readonly_storage_buffers.l
        num_readwrite_storage_textures.l
        num_readwrite_storage_buffers.l
        num_uniform_buffers.l
        threadcount_x.l                   ; must match [numthreads(x,y,z)] in the shader
        threadcount_y.l
        threadcount_z.l
        props.l                           ; SDL_PropertiesID
    EndStructure

    Structure SDL_GPUStorageBufferReadWriteBinding Align #PB_Structure_AlignC
        *buffer                           ; SDL_GPUBuffer *  (needs COMPUTE_STORAGE_WRITE usage)
        cycle.b
        padding1.b
        padding2.b
        padding3.b
    EndStructure

    Structure SDL_GPUStorageTextureReadWriteBinding Align #PB_Structure_AlignC
        *texture                          ; SDL_GPUTexture *  (Phase 3C)
        mip_level.l
        layer.l
        cycle.b
        padding1.b
        padding2.b
        padding3.b
    EndStructure
    ;}

    ;{ FPoint + FRect (SDL_rect.h - float versions used by the Renderer)
    Structure SDL_FPoint Align #PB_Structure_AlignC
        x.f
        y.f
    EndStructure

    Structure SDL_FRect Align #PB_Structure_AlignC
        x.f
        y.f
        w.f
        h.f
    EndStructure
    ;}

    ;{ BlendMode (SDL_blendmode.h - SDL_BlendMode, Uint32 bitfield)
    #SDL_BLENDMODE_NONE                = $00000000
    #SDL_BLENDMODE_BLEND               = $00000001
    #SDL_BLENDMODE_BLEND_PREMULTIPLIED = $00000010
    #SDL_BLENDMODE_ADD                 = $00000002
    #SDL_BLENDMODE_ADD_PREMULTIPLIED   = $00000020
    #SDL_BLENDMODE_MOD                 = $00000004
    #SDL_BLENDMODE_MUL                 = $00000008
    #SDL_BLENDMODE_INVALID             = $7FFFFFFF
    ;}

    ;{ ScaleMode (SDL_surface.h - SDL_ScaleMode enum)
    #SDL_SCALEMODE_INVALID  = -1
    #SDL_SCALEMODE_NEAREST  = 0
    #SDL_SCALEMODE_LINEAR   = 1
    #SDL_SCALEMODE_PIXELART = 2
    ;}

    ;{ FlipMode (SDL_surface.h - SDL_FlipMode enum)
    #SDL_FLIP_NONE                  = 0
    #SDL_FLIP_HORIZONTAL            = 1
    #SDL_FLIP_VERTICAL              = 2
    #SDL_FLIP_HORIZONTAL_AND_VERTICAL = 3
    ;}

    ;{ Texture access + address mode (SDL_render.h)
    #SDL_TEXTUREACCESS_STATIC    = 0
    #SDL_TEXTUREACCESS_STREAMING = 1
    #SDL_TEXTUREACCESS_TARGET    = 2

    #SDL_TEXTURE_ADDRESS_INVALID = -1
    #SDL_TEXTURE_ADDRESS_AUTO    = 0
    #SDL_TEXTURE_ADDRESS_CLAMP   = 1
    #SDL_TEXTURE_ADDRESS_WRAP    = 2
    ;}

    ;{ Logical presentation (SDL_render.h - SDL_RendererLogicalPresentation enum)
    #SDL_LOGICAL_PRESENTATION_DISABLED      = 0
    #SDL_LOGICAL_PRESENTATION_STRETCH       = 1
    #SDL_LOGICAL_PRESENTATION_LETTERBOX     = 2
    #SDL_LOGICAL_PRESENTATION_OVERSCAN      = 3
    #SDL_LOGICAL_PRESENTATION_INTEGER_SCALE = 4
    ;}

    ;{ Renderer convenience constants (SDL_render.h)
    #SDL_RENDERER_VSYNC_DISABLED = 0    ; pass to SetRenderVSync
    #SDL_RENDERER_VSYNC_ADAPTIVE = -1   ; adaptive vsync (driver-dependent)
    #SDL_SOFTWARE_RENDERER       = "software"   ; renderer name for forced-software path
    ;}

    ;{ Common pixel formats (SDL_pixels.h - subset for now, full Pixels slice TBD)
    #SDL_PIXELFORMAT_UNKNOWN      = 0
    #SDL_PIXELFORMAT_INDEX8       = $13000801
    #SDL_PIXELFORMAT_RGB24        = $17101803
    #SDL_PIXELFORMAT_BGR24        = $17401803
    #SDL_PIXELFORMAT_XRGB8888     = $16161804
    #SDL_PIXELFORMAT_XBGR8888     = $16561804
    #SDL_PIXELFORMAT_ARGB8888     = $16362004
    #SDL_PIXELFORMAT_RGBA8888     = $16462004
    #SDL_PIXELFORMAT_ABGR8888     = $16762004
    #SDL_PIXELFORMAT_BGRA8888     = $16862004
    ;}

    ;{ Surface flags (SDL_surface.h - SDL_SurfaceFlags, Uint32 bitfield)
    #SDL_SURFACE_PREALLOCATED   = $00000001
    #SDL_SURFACE_LOCK_NEEDED    = $00000002
    #SDL_SURFACE_LOCKED         = $00000004
    #SDL_SURFACE_SIMD_ALIGNED   = $00000008
    ;}

    ;{ Surface (SDL_surface.h - 8 fields, x64 = 48 bytes after C alignment)
    ; #PB_Structure_AlignC inserts the same trailing-int padding C does (4 bytes
    ; after the last int before each pointer field). No manual padding needed.
    Structure SDL_Surface Align #PB_Structure_AlignC
        flags.l                ; SDL_SurfaceFlags
        format.l               ; SDL_PixelFormat
        w.l
        h.l
        pitch.l                ; bytes per row
        *pixels                ; void *
        refcount.l
        *reserved              ; void * (internal)
    EndStructure
    ;}

    ;{ Window flags (SDL_video.h - SDL_WindowFlags, Uint64 bitfield)
    #SDL_WINDOW_FULLSCREEN          = $0000000000000001
    #SDL_WINDOW_OPENGL              = $0000000000000002
    #SDL_WINDOW_OCCLUDED            = $0000000000000004
    #SDL_WINDOW_HIDDEN              = $0000000000000008
    #SDL_WINDOW_BORDERLESS          = $0000000000000010
    #SDL_WINDOW_RESIZABLE           = $0000000000000020
    #SDL_WINDOW_MINIMIZED           = $0000000000000040
    #SDL_WINDOW_MAXIMIZED           = $0000000000000080
    #SDL_WINDOW_MOUSE_GRABBED       = $0000000000000100
    #SDL_WINDOW_INPUT_FOCUS         = $0000000000000200
    #SDL_WINDOW_MOUSE_FOCUS         = $0000000000000400
    #SDL_WINDOW_EXTERNAL            = $0000000000000800
    #SDL_WINDOW_MODAL               = $0000000000001000
    #SDL_WINDOW_HIGH_PIXEL_DENSITY  = $0000000000002000
    #SDL_WINDOW_MOUSE_CAPTURE       = $0000000000004000
    #SDL_WINDOW_MOUSE_RELATIVE_MODE = $0000000000008000
    #SDL_WINDOW_ALWAYS_ON_TOP       = $0000000000010000
    #SDL_WINDOW_UTILITY             = $0000000000020000
    #SDL_WINDOW_TOOLTIP             = $0000000000040000
    #SDL_WINDOW_POPUP_MENU          = $0000000000080000
    #SDL_WINDOW_KEYBOARD_GRABBED    = $0000000000100000
    #SDL_WINDOW_FILL_DOCUMENT       = $0000000000200000
    #SDL_WINDOW_VULKAN              = $0000000010000000
    #SDL_WINDOW_METAL               = $0000000020000000
    #SDL_WINDOW_TRANSPARENT         = $0000000040000000

    ; Special window-position values for CreateWindow / SetWindowPosition
    #SDL_WINDOWPOS_UNDEFINED = $1FFF0000   ; let the OS choose
    #SDL_WINDOWPOS_CENTERED  = $2FFF0000   ; center on primary display
    ;}

    ;{ Flash operation (SDL_video.h - SDL_FlashOperation enum, for FlashWindow)
    #SDL_FLASH_CANCEL         = 0
    #SDL_FLASH_BRIEFLY        = 1
    #SDL_FLASH_UNTIL_FOCUSED  = 2
    ;}

    ;{ Color (SDL_pixels.h - SDL_Color struct, RGBA bytes)
    Structure SDL_Color Align #PB_Structure_AlignC
        r.a
        g.a
        b.a
        a.a
    EndStructure
    ;}

    ;{ Display mode (SDL_video.h - SDL_DisplayMode struct)
    ; format is SDL_PixelFormat (Uint32 enum). Internal pointer is opaque.
    Structure SDL_DisplayMode Align #PB_Structure_AlignC
        displayID.l
        format.l                      ; SDL_PixelFormat
        w.l
        h.l
        pixel_density.f
        refresh_rate.f
        refresh_rate_numerator.l
        refresh_rate_denominator.l
        *internal                     ; SDL_DisplayModeData * (opaque)
    EndStructure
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

    ;{ Video / Window management (SDL_video.h - Phase 1)
    ; Drivers + system
    Declare.l GetNumVideoDrivers()
    Declare.s GetVideoDriver(Index.l)
    Declare.s GetCurrentVideoDriver()

    ; Displays
    Declare.i GetDisplays(*OutCount)                    ; SDL_DisplayID *, FreeMem when done
    Declare.l GetPrimaryDisplay()
    Declare.s GetDisplayName(DisplayID.l)
    Declare.b GetDisplayBounds(DisplayID.l, *OutRect.SDL_Rect)
    Declare.b GetDisplayUsableBounds(DisplayID.l, *OutRect.SDL_Rect)
    Declare.i GetCurrentDisplayMode(DisplayID.l)        ; const SDL_DisplayMode * (do not free)
    Declare.i GetDesktopDisplayMode(DisplayID.l)
    Declare.l GetDisplayForWindow(*Window)

    ; Window lifecycle
    Declare.i CreateWindow(Title.s, W.l, H.l, Flags.q)
    Declare   DestroyWindow(*Window)
    Declare.i GetWindows(*OutCount)                     ; SDL_Window **, FreeMem when done
    Declare.l GetWindowID(*Window)
    Declare.i GetWindowFromID(WindowID.l)

    ; Window properties / queries
    ; Note: SDL_GetWindowTitle/SDL_SetWindowTitle/SDL_HideWindow collide with PB's Window library.
    ; Renamed to noun-first form (WindowGetTitle/WindowSetTitle/WindowHide) to avoid clash.
    Declare.s WindowGetTitle(*Window)
    Declare.b WindowSetTitle(*Window, Title.s)
    Declare.b GetWindowSize(*Window, *OutW, *OutH)
    Declare.b SetWindowSize(*Window, W.l, H.l)
    Declare.b GetWindowSizeInPixels(*Window, *OutW, *OutH)
    Declare.b GetWindowPosition(*Window, *OutX, *OutY)
    Declare.b SetWindowPosition(*Window, X.l, Y.l)
    Declare.q GetWindowFlags(*Window)
    Declare.f GetWindowDisplayScale(*Window)

    ; Window visibility / state
    Declare.b ShowWindow(*Window)
    Declare.b WindowHide(*Window)
    Declare.b RaiseWindow(*Window)
    Declare.b MaximizeWindow(*Window)
    Declare.b MinimizeWindow(*Window)
    Declare.b RestoreWindow(*Window)
    Declare.b SetWindowResizable(*Window, Resizable.b)
    Declare.b SetWindowFullscreen(*Window, Fullscreen.b)
    Declare.b SetWindowBordered(*Window, Bordered.b)

    ; Window surface (simple painting - no Renderer needed)
    Declare.i GetWindowSurface(*Window)                 ; SDL_Surface * (do not destroy directly)
    Declare.b UpdateWindowSurface(*Window)
    Declare.b DestroyWindowSurface(*Window)
    Declare.b FillSurfaceRect(*Surface, *Rect.SDL_Rect, MappedColor.l)
    Declare.l MapSurfaceRGB(*Surface, R.b, G.b, B.b)
    Declare.l MapSurfaceRGBA(*Surface, R.b, G.b, B.b, A.b)
    ;}

    ;{ GPU (SDL_gpu.h - Phase 3A: device + swapchain + render pass)
    ; Drivers
    Declare.l GetNumGPUDrivers()
    Declare.s GetGPUDriver(Index.l)

    ; Device lifecycle
    Declare.i CreateGPUDevice(FormatFlags.l, DebugMode.b, Name.s)
    Declare.i CreateGPUDeviceWithProperties(Props.l)
    Declare   DestroyGPUDevice(*Device)
    Declare.s GetGPUDeviceDriver(*Device)
    Declare.l GetGPUDeviceProperties(*Device)
    Declare.l GetGPUShaderFormats(*Device)

    ; Window claim + swapchain
    Declare.b ClaimWindowForGPUDevice(*Device, *Window)
    Declare   ReleaseWindowFromGPUDevice(*Device, *Window)
    Declare.b WindowSupportsGPUPresentMode(*Device, *Window, PresentMode.l)
    Declare.b WindowSupportsGPUSwapchainComposition(*Device, *Window, Composition.l)
    Declare.l GetGPUSwapchainTextureFormat(*Device, *Window)
    Declare.b SetGPUSwapchainParameters(*Device, *Window, Composition.l, PresentMode.l)
    Declare.b SetGPUAllowedFramesInFlight(*Device, AllowedFramesInFlight.l)
    Declare.b WaitForGPUSwapchain(*Device, *Window)

    ; Command buffers + swapchain texture acquisition
    Declare.i AcquireGPUCommandBuffer(*Device)
    Declare.b AcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
    Declare.b WaitAndAcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
    Declare.b SubmitGPUCommandBuffer(*CommandBuffer)
    Declare.i SubmitGPUCommandBufferAndAcquireFence(*CommandBuffer)
    Declare.b CancelGPUCommandBuffer(*CommandBuffer)

    ; Render pass
    Declare.i BeginGPURenderPass(*CommandBuffer, *ColorTargets.SDL_GPUColorTargetInfo, NumColorTargets.l, *DepthStencilTarget.SDL_GPUDepthStencilTargetInfo)
    Declare   EndGPURenderPass(*RenderPass)
    Declare   SetGPUViewport(*RenderPass, *Viewport.SDL_GPUViewport)
    Declare   SetGPUScissor(*RenderPass, *Scissor.SDL_Rect)

    ; Fences + sync
    Declare.b WaitForGPUFences(*Device, WaitAll.b, *Fences, NumFences.l)
    Declare.b QueryGPUFence(*Device, *Fence)
    Declare   ReleaseGPUFence(*Device, *Fence)
    Declare.b WaitForGPUIdle(*Device)

    ; Pixel format conversions
    Declare.l GetGPUTextureFormatFromPixelFormat(PixelFormat.l)
    Declare.l GetPixelFormatFromGPUTextureFormat(TextureFormat.l)

    ; --- Phase 3B ---
    ; Shaders
    Declare.i CreateGPUShader(*Device, *CreateInfo.SDL_GPUShaderCreateInfo)
    Declare   ReleaseGPUShader(*Device, *Shader)

    ; Graphics pipelines
    Declare.i CreateGPUGraphicsPipeline(*Device, *CreateInfo.SDL_GPUGraphicsPipelineCreateInfo)
    Declare   ReleaseGPUGraphicsPipeline(*Device, *Pipeline)

    ; Buffers
    Declare.i CreateGPUBuffer(*Device, *CreateInfo.SDL_GPUBufferCreateInfo)
    Declare   ReleaseGPUBuffer(*Device, *Buffer)
    Declare   SetGPUBufferName(*Device, *Buffer, Name.s)

    ; Transfer buffers + mapping
    Declare.i CreateGPUTransferBuffer(*Device, *CreateInfo.SDL_GPUTransferBufferCreateInfo)
    Declare   ReleaseGPUTransferBuffer(*Device, *TransferBuffer)
    Declare.i MapGPUTransferBuffer(*Device, *TransferBuffer, Cycle.b)
    Declare   UnmapGPUTransferBuffer(*Device, *TransferBuffer)

    ; Copy pass (used for buffer/texture uploads)
    Declare.i BeginGPUCopyPass(*CommandBuffer)
    Declare   EndGPUCopyPass(*CopyPass)
    Declare   UploadToGPUBuffer(*CopyPass, *Source.SDL_GPUTransferBufferLocation, *Destination.SDL_GPUBufferRegion, Cycle.b)

    ; Render pass binding + draw
    Declare   BindGPUGraphicsPipeline(*RenderPass, *Pipeline)
    Declare   BindGPUVertexBuffers(*RenderPass, FirstSlot.l, *Bindings.SDL_GPUBufferBinding, NumBindings.l)
    Declare   DrawGPUPrimitives(*RenderPass, NumVertices.l, NumInstances.l, FirstVertex.l, FirstInstance.l)

    ; --- Phase 3C: Textures + samplers + indexed draw ---
    ; Textures
    Declare.i CreateGPUTexture(*Device, *CreateInfo.SDL_GPUTextureCreateInfo)
    Declare   ReleaseGPUTexture(*Device, *Texture)
    Declare   SetGPUTextureName(*Device, *Texture, Name.s)
    Declare.l CalculateGPUTextureFormatSize(Format.l, Width.l, Height.l, DepthOrLayerCount.l)

    ; Samplers
    Declare.i CreateGPUSampler(*Device, *CreateInfo.SDL_GPUSamplerCreateInfo)
    Declare   ReleaseGPUSampler(*Device, *Sampler)

    ; Texture data movement (in a copy pass for upload/download, on a cmd buffer for blit/mipmaps)
    Declare   UploadToGPUTexture(*CopyPass, *Source.SDL_GPUTextureTransferInfo, *Destination.SDL_GPUTextureRegion, Cycle.b)
    Declare   DownloadFromGPUTexture(*CopyPass, *Source.SDL_GPUTextureRegion, *Destination.SDL_GPUTextureTransferInfo)
    Declare   BlitGPUTexture(*CommandBuffer, *Info.SDL_GPUBlitInfo)
    Declare   GenerateMipmapsForGPUTexture(*CommandBuffer, *Texture)

    ; Texture+sampler bindings (per stage)
    Declare   BindGPUVertexSamplers(*RenderPass, FirstSlot.l, *Bindings.SDL_GPUTextureSamplerBinding, NumBindings.l)
    Declare   BindGPUFragmentSamplers(*RenderPass, FirstSlot.l, *Bindings.SDL_GPUTextureSamplerBinding, NumBindings.l)

    ; Storage bindings (per stage) - complete the trio with the compute ones we have
    Declare   BindGPUVertexStorageBuffers(*RenderPass, FirstSlot.l, *StorageBuffers, NumBindings.l)
    Declare   BindGPUFragmentStorageBuffers(*RenderPass, FirstSlot.l, *StorageBuffers, NumBindings.l)
    Declare   BindGPUVertexStorageTextures(*RenderPass, FirstSlot.l, *StorageTextures, NumBindings.l)
    Declare   BindGPUFragmentStorageTextures(*RenderPass, FirstSlot.l, *StorageTextures, NumBindings.l)

    ; Indexed drawing
    Declare   BindGPUIndexBuffer(*RenderPass, *Binding.SDL_GPUBufferBinding, IndexElementSize.l)
    Declare   DrawGPUIndexedPrimitives(*RenderPass, NumIndices.l, NumInstances.l, FirstIndex.l, VertexOffset.l, FirstInstance.l)

    ; --- Phase 3D ---
    ; Uniforms - push small data ("push constants") to a shader stage's uniform slot
    Declare   PushGPUVertexUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
    Declare   PushGPUFragmentUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
    Declare   PushGPUComputeUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)

    ; Compute pipeline
    Declare.i CreateGPUComputePipeline(*Device, *CreateInfo.SDL_GPUComputePipelineCreateInfo)
    Declare   ReleaseGPUComputePipeline(*Device, *Pipeline)
    Declare.i BeginGPUComputePass(*CommandBuffer, *StorageTextureBindings.SDL_GPUStorageTextureReadWriteBinding, NumTextureBindings.l, *StorageBufferBindings.SDL_GPUStorageBufferReadWriteBinding, NumBufferBindings.l)
    Declare   EndGPUComputePass(*ComputePass)
    Declare   BindGPUComputePipeline(*ComputePass, *Pipeline)
    Declare   DispatchGPUCompute(*ComputePass, GroupCountX.l, GroupCountY.l, GroupCountZ.l)
    Declare   DispatchGPUComputeIndirect(*ComputePass, *Buffer, Offset.l)
    Declare   BindGPUComputeStorageBuffers(*ComputePass, FirstSlot.l, *StorageBuffers, NumBindings.l)
    Declare   BindGPUComputeStorageTextures(*ComputePass, FirstSlot.l, *StorageTextures, NumBindings.l)

    ; --- Phase 3E ---
    ; Capability queries - call before / after device creation to validate support.
    Declare.b GPUSupportsShaderFormats(FormatFlags.l, Name.s)
    Declare.b GPUSupportsProperties(Props.l)
    Declare.b GPUTextureSupportsFormat(*Device, Format.l, Type.l, Usage.l)
    Declare.b GPUTextureSupportsSampleCount(*Device, Format.l, SampleCount.l)
    Declare.l GPUTextureFormatTexelBlockSize(Format.l)

    ; Render-pass dynamic state (stencil ref + blend constants).
    Declare   SetGPUStencilReference(*RenderPass, Reference.a)
    Declare   SetGPUBlendConstants(*RenderPass, *BlendConstants.SDL_FColor)

    ; --- Phase 3F mop-up ---
    ; Copy-pass extras (download + buffer/texture-to-buffer/texture).
    Declare   DownloadFromGPUBuffer(*CopyPass, *Source.SDL_GPUBufferRegion, *Destination.SDL_GPUTransferBufferLocation)
    Declare   CopyGPUBufferToBuffer(*CopyPass, *Source.SDL_GPUBufferLocation, *Destination.SDL_GPUBufferLocation, Size.l, Cycle.b)
    Declare   CopyGPUTextureToTexture(*CopyPass, *Source.SDL_GPUTextureLocation, *Destination.SDL_GPUTextureLocation, W.l, H.l, D.l, Cycle.b)

    ; Indirect draws (GPU-driven: buffer holds an array of *IndirectDrawCommand).
    Declare   DrawGPUPrimitivesIndirect(*RenderPass, *Buffer, Offset.l, DrawCount.l)
    Declare   DrawGPUIndexedPrimitivesIndirect(*RenderPass, *Buffer, Offset.l, DrawCount.l)

    ; Compute samplers (texture+sampler binding inside a compute pass).
    Declare   BindGPUComputeSamplers(*ComputePass, FirstSlot.l, *Bindings.SDL_GPUTextureSamplerBinding, NumBindings.l)

    ; Debug labels (RenderDoc / PIX / Xcode / Vulkan validation see these).
    Declare   PushGPUDebugGroup(*CommandBuffer, Name.s)
    Declare   PopGPUDebugGroup(*CommandBuffer)
    Declare   InsertGPUDebugLabel(*CommandBuffer, Text.s)
    ;}

    ;{ Renderer (SDL_render.h - Phase 2: hardware-accelerated 2D)
    ; Drivers
    Declare.l GetNumRenderDrivers()
    Declare.s GetRenderDriver(Index.l)

    ; Lifecycle
    Declare.i CreateRenderer(*Window, Name.s)
    Declare.b CreateWindowAndRenderer(Title.s, W.l, H.l, WindowFlags.q, *OutWindow, *OutRenderer)
    Declare.i CreateSoftwareRenderer(*Surface)
    Declare   DestroyRenderer(*Renderer)
    Declare.i GetRenderer(*Window)
    Declare.i GetRenderWindow(*Renderer)
    Declare.s GetRendererName(*Renderer)
    Declare.l GetRendererProperties(*Renderer)
    Declare.b FlushRenderer(*Renderer)

    ; Drawing state
    Declare.b SetRenderDrawColor(*Renderer, R.b, G.b, B.b, A.b)
    Declare.b GetRenderDrawColor(*Renderer, *OutR, *OutG, *OutB, *OutA)
    Declare.b SetRenderDrawBlendMode(*Renderer, BlendMode.l)
    Declare.b GetRenderDrawBlendMode(*Renderer, *OutBlendMode)
    Declare.b SetRenderVSync(*Renderer, VSync.l)
    Declare.b GetRenderVSync(*Renderer, *OutVSync)

    ; Frame
    Declare.b RenderClear(*Renderer)
    Declare.b RenderPresent(*Renderer)

    ; Primitive drawing (all coords are float)
    Declare.b RenderPoint(*Renderer, X.f, Y.f)
    Declare.b RenderPoints(*Renderer, *Points.SDL_FPoint, Count.l)
    Declare.b RenderLine(*Renderer, X1.f, Y1.f, X2.f, Y2.f)
    Declare.b RenderLines(*Renderer, *Points.SDL_FPoint, Count.l)
    Declare.b RenderRect(*Renderer, *Rect.SDL_FRect)
    Declare.b RenderRects(*Renderer, *Rects.SDL_FRect, Count.l)
    Declare.b RenderFillRect(*Renderer, *Rect.SDL_FRect)
    Declare.b RenderFillRects(*Renderer, *Rects.SDL_FRect, Count.l)

    ; Debug text - a small built-in font for diagnostics (NOT for production UI)
    Declare.b RenderDebugText(*Renderer, X.f, Y.f, Str.s)

    ; Viewport / clip / scale / logical presentation
    Declare.b SetRenderViewport(*Renderer, *Rect.SDL_Rect)
    Declare.b GetRenderViewport(*Renderer, *OutRect.SDL_Rect)
    Declare.b RenderViewportSet(*Renderer)
    Declare.b SetRenderClipRect(*Renderer, *Rect.SDL_Rect)
    Declare.b GetRenderClipRect(*Renderer, *OutRect.SDL_Rect)
    Declare.b RenderClipEnabled(*Renderer)
    Declare.b SetRenderScale(*Renderer, ScaleX.f, ScaleY.f)
    Declare.b GetRenderScale(*Renderer, *OutScaleX, *OutScaleY)
    Declare.b SetRenderLogicalPresentation(*Renderer, W.l, H.l, Mode.l)
    Declare.b GetRenderLogicalPresentation(*Renderer, *OutW, *OutH, *OutMode)

    ; Output sizes
    Declare.b GetRenderOutputSize(*Renderer, *OutW, *OutH)
    Declare.b GetCurrentRenderOutputSize(*Renderer, *OutW, *OutH)

    ; Coordinate transforms
    Declare.b RenderCoordinatesFromWindow(*Renderer, WinX.f, WinY.f, *OutX, *OutY)
    Declare.b RenderCoordinatesToWindow(*Renderer, X.f, Y.f, *OutWinX, *OutWinY)
    Declare.b ConvertEventToRenderCoordinates(*Renderer, *Event.SDL_Event)

    ; Render target
    Declare.b SetRenderTarget(*Renderer, *Texture)
    Declare.i GetRenderTarget(*Renderer)

    ; Read pixels back from the renderer (allocates an SDL_Surface, caller destroys)
    Declare.i RenderReadPixels(*Renderer, *Rect.SDL_Rect)

    ; Texture lifecycle (TextureCreate renamed - PB reserves CreateTexture from 3D Texture lib)
    Declare.i TextureCreate(*Renderer, PixelFormat.l, Access.l, W.l, H.l)
    Declare.i CreateTextureFromSurface(*Renderer, *Surface)
    Declare   DestroyTexture(*Texture)
    Declare.b GetTextureSize(*Texture, *OutW, *OutH)
    Declare.l GetTextureProperties(*Texture)
    Declare.i GetRendererFromTexture(*Texture)

    ; Texture state
    Declare.b SetTextureBlendMode(*Texture, BlendMode.l)
    Declare.b GetTextureBlendMode(*Texture, *OutBlendMode)
    Declare.b SetTextureAlphaMod(*Texture, Alpha.b)
    Declare.b GetTextureAlphaMod(*Texture, *OutAlpha)
    Declare.b SetTextureColorMod(*Texture, R.b, G.b, B.b)
    Declare.b GetTextureColorMod(*Texture, *OutR, *OutG, *OutB)
    Declare.b SetTextureScaleMode(*Texture, ScaleMode.l)
    Declare.b GetTextureScaleMode(*Texture, *OutScaleMode)
    Declare.b SetRenderTextureAddressMode(*Renderer, UMode.l, VMode.l)
    Declare.b GetRenderTextureAddressMode(*Renderer, *OutUMode, *OutVMode)

    ; Texture pixel data
    Declare.b UpdateTexture(*Texture, *Rect.SDL_Rect, *Pixels, Pitch.l)
    Declare.b LockTexture(*Texture, *Rect.SDL_Rect, *OutPixelsPtr, *OutPitch)
    Declare.b LockTextureToSurface(*Texture, *Rect.SDL_Rect, *OutSurfacePtr)
    Declare   UnlockTexture(*Texture)

    ; Texture rendering
    Declare.b RenderTexture(*Renderer, *Texture, *SrcRect.SDL_FRect, *DstRect.SDL_FRect)
    Declare.b RenderTextureRotated(*Renderer, *Texture, *SrcRect.SDL_FRect, *DstRect.SDL_FRect, Angle.d, *Center.SDL_FPoint, Flip.l)
    Declare.b RenderTextureTiled(*Renderer, *Texture, *SrcRect.SDL_FRect, Scale.f, *DstRect.SDL_FRect)
    Declare.b RenderTextureAffine(*Renderer, *Texture, *SrcRect.SDL_FRect, *Origin.SDL_FPoint, *Right.SDL_FPoint, *Down.SDL_FPoint)
    ;}

    ;{ Audio (SDL_audio.h - Phase A: device + stream basics)
    ; SDL_AudioFormat is a 16-bit bitfield: low byte = bit size, high bits
    ; encode signed/float/big-endian. Use the named constants below; raw
    ; bit-manipulation macros (SDL_AUDIO_BITSIZE, _ISFLOAT, etc.) are skipped.
    #SDL_AUDIO_UNKNOWN  = $0000
    #SDL_AUDIO_U8       = $0008
    #SDL_AUDIO_S8       = $8008
    #SDL_AUDIO_S16LE    = $8010
    #SDL_AUDIO_S16BE    = $9010
    #SDL_AUDIO_S32LE    = $8020
    #SDL_AUDIO_S32BE    = $9020
    #SDL_AUDIO_F32LE    = $8120
    #SDL_AUDIO_F32BE    = $9120
    ; Native-endian aliases (Windows = little-endian, so these match the LE ones).
    #SDL_AUDIO_S16      = #SDL_AUDIO_S16LE
    #SDL_AUDIO_S32      = #SDL_AUDIO_S32LE
    #SDL_AUDIO_F32      = #SDL_AUDIO_F32LE

    ; Magic device IDs - pass these to OpenAudioDeviceStream to use the system default.
    #SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK  = $FFFFFFFF
    #SDL_AUDIO_DEVICE_DEFAULT_RECORDING = $FFFFFFFE

    Structure SDL_AudioSpec Align #PB_Structure_AlignC
        format.l                  ; SDL_AudioFormat (Uint16, padded to int in the struct)
        channels.l                ; mono = 1, stereo = 2, etc.
        freq.l                    ; samples per second (Hz)
    EndStructure

    ; Driver enumeration
    Declare.l GetNumAudioDrivers()
    Declare.s GetAudioDriver(Index.l)
    Declare.s GetCurrentAudioDriver()

    ; Device enumeration
    Declare.i GetAudioPlaybackDevices(*OutCount)      ; SDL_AudioDeviceID *, FreeMem when done
    Declare.s GetAudioDeviceName(DeviceID.l)

    ; Stream lifecycle (the high-level "open device + stream + bind" shortcut).
    ; Callback may be 0 / @YourCallback() (SDLCALL void(*)(*userdata, *stream, additional, total))
    Declare.i OpenAudioDeviceStream(DeviceID.l, *Spec.SDL_AudioSpec, *Callback, *UserData)
    Declare   DestroyAudioStream(*Stream)
    Declare.l GetAudioStreamDevice(*Stream)

    ; Pushing / pulling samples + queue introspection.
    Declare.b PutAudioStreamData(*Stream, *Buf, Len.l)
    Declare.l GetAudioStreamQueued(*Stream)
    Declare.b FlushAudioStream(*Stream)

    ; Playback control (pauses the underlying device the stream is bound to).
    Declare.b PauseAudioStreamDevice(*Stream)
    Declare.b ResumeAudioStreamDevice(*Stream)
    Declare.b AudioStreamDevicePaused(*Stream)

    ; --- Phase B: WAV loading + format conversion ---
    ; LoadWAV allocates *OutBuf - call FreeMem(PeekI(*OutBuf)) when done.
    Declare.b LoadWAV(Path.s, *OutSpec.SDL_AudioSpec, *OutBuf, *OutLen)
    Declare.b ConvertAudioSamples(*SrcSpec.SDL_AudioSpec, *SrcData, SrcLen.l, *DstSpec.SDL_AudioSpec, *OutBuf, *OutLen)
    Declare.l GetSilenceValueForFormat(Format.l)
    Declare.s GetAudioFormatName(Format.l)

    ; --- Phase C: manual streams, mixing, gain ---
    ; Manual device open/close. *Spec can be 0 to use the device's preferred spec.
    Declare.l OpenAudioDevice(DeviceID.l, *Spec.SDL_AudioSpec)
    Declare   CloseAudioDevice(DeviceID.l)
    Declare.b IsAudioDevicePhysical(DeviceID.l)
    Declare.b IsAudioDevicePlayback(DeviceID.l)

    ; Streams: create + bind to a device (multiple streams on one device auto-mix).
    Declare.i CreateAudioStream(*SrcSpec.SDL_AudioSpec, *DstSpec.SDL_AudioSpec)
    Declare.b BindAudioStream(DeviceID.l, *Stream)
    Declare.b BindAudioStreams(DeviceID.l, *StreamsArray, NumStreams.l)
    Declare   UnbindAudioStream(*Stream)
    Declare   UnbindAudioStreams(*StreamsArray, NumStreams.l)

    ; Per-stream format + pitch (frequency ratio = playback speed multiplier).
    Declare.b GetAudioStreamFormat(*Stream, *OutSrcSpec.SDL_AudioSpec, *OutDstSpec.SDL_AudioSpec)
    Declare.b SetAudioStreamFormat(*Stream, *SrcSpec.SDL_AudioSpec, *DstSpec.SDL_AudioSpec)
    Declare.f GetAudioStreamFrequencyRatio(*Stream)
    Declare.b SetAudioStreamFrequencyRatio(*Stream, Ratio.f)

    ; Gain controls (1.0 = unchanged, 0.0 = silent; can exceed 1.0 for boost).
    Declare.f GetAudioDeviceGain(DeviceID.l)
    Declare.b SetAudioDeviceGain(DeviceID.l, Gain.f)
    Declare.f GetAudioStreamGain(*Stream)
    Declare.b SetAudioStreamGain(*Stream, Gain.f)

    ; Manual mixer (additive into *Dst, scaling *Src by Volume).
    Declare.b MixAudio(*Dst, *Src, Format.l, Len.l, Volume.f)

    ; Stream properties (the SDL_PropertiesID-keyed bag of extras).
    Declare.l GetAudioStreamProperties(*Stream)

    ; --- Phase D: callbacks, recording, channel maps, locking ---
    ; Recording device enumeration (parallel to GetAudioPlaybackDevices).
    Declare.i GetAudioRecordingDevices(*OutCount)         ; SDL_AudioDeviceID *, FreeMem when done

    ; Channel maps. Returned int[] is SDL-allocated; FreeMem when done.
    Declare.i GetAudioDeviceChannelMap(DeviceID.l, *OutCount)
    Declare.i GetAudioStreamInputChannelMap(*Stream, *OutCount)
    Declare.b SetAudioStreamInputChannelMap(*Stream, *ChMap, Count.l)
    Declare.i GetAudioStreamOutputChannelMap(*Stream, *OutCount)
    Declare.b SetAudioStreamOutputChannelMap(*Stream, *ChMap, Count.l)

    ; Locking - serialize access to the stream from the callback thread.
    Declare.b LockAudioStream(*Stream)
    Declare.b UnlockAudioStream(*Stream)

    ; Drop everything currently queued.
    Declare.b ClearAudioStream(*Stream)

    ; Callbacks. The user writes ProcedureC MyCb(...) and passes @MyCb().
    ; SDL_AudioStreamCallback signature:
    ;   void (SDLCALL *cb)(void *userdata, SDL_AudioStream *stream,
    ;                      int additional_amount, int total_amount)
    Declare.b SetAudioStreamGetCallback(*Stream, *Callback, *UserData)
    Declare.b SetAudioStreamPutCallback(*Stream, *Callback, *UserData)

    ; Postmix callback - runs after SDL has mixed everything for a device.
    ; SDL_AudioPostmixCallback signature:
    ;   void (SDLCALL *cb)(void *userdata, const SDL_AudioSpec *spec,
    ;                      float *buffer, int buflen)
    Declare.b SetAudioPostmixCallback(DeviceID.l, *Callback, *UserData)
    ;}

    ;{ Timer (SDL_timer.h - high-resolution clocks, delays, callback timers)
    ; SDL_TimerID is Uint32. AddTimer's callback signature (ProcedureC):
    ;   Uint32 cb(void *userdata, SDL_TimerID id, Uint32 interval)
    ; Returning 0 cancels the timer; returning N reschedules for N ms.
    ; AddTimerNS uses the .Q (Uint64) variants.
    Declare.q GetTicks()                       ; ms since SDL init, monotonic
    Declare.q GetTicksNS()                     ; ns since SDL init, monotonic
    Declare.q GetPerformanceCounter()          ; raw high-res counter
    Declare.q GetPerformanceFrequency()        ; counter ticks per second
    ; Note: `Delay` is reserved by PB even inside modules, so this is DelayMs.
    Declare   DelayMs(Ms.l)
    Declare   DelayNS(Ns.q)
    Declare   DelayPrecise(Ns.q)               ; spin-wait the last bit for vsync-grade accuracy
    Declare.l AddTimer(Interval.l, *Callback, *UserData)        ; returns SDL_TimerID or 0
    Declare.l AddTimerNS(Interval.q, *Callback, *UserData)      ; same but ns
    Declare.b RemoveTimer(TimerID.l)
    ;}

    ;{ IOStream (SDL_iostream.h - universal byte-stream abstraction)
    ; SDL_IOStatus
    #SDL_IO_STATUS_READY      = 0
    #SDL_IO_STATUS_ERROR      = 1
    #SDL_IO_STATUS_EOF        = 2
    #SDL_IO_STATUS_NOT_READY  = 3
    #SDL_IO_STATUS_READONLY   = 4
    #SDL_IO_STATUS_WRITEONLY  = 5

    ; SDL_IOWhence
    #SDL_IO_SEEK_SET = 0
    #SDL_IO_SEEK_CUR = 1
    #SDL_IO_SEEK_END = 2

    ; SDL_IOStreamInterface - for SDL_OpenIO with a user-defined source.
    ; Each field is a C function pointer; in PB you'd set them with @YourProcedureC().
    ;   size(*userdata)                                       -> Sint64
    ;   seek(*userdata, offset.q, whence.l)                   -> Sint64
    ;   read(*userdata, *ptr, size.q, *outStatus)             -> size_t
    ;   write(*userdata, *ptr, size.q, *outStatus)            -> size_t
    ;   flush(*userdata, *outStatus)                          -> bool
    ;   close(*userdata)                                      -> bool
    Structure SDL_IOStreamInterface Align #PB_Structure_AlignC
        version.l
        *size_func
        *seek_func
        *read_func
        *write_func
        *flush_func
        *close_func
    EndStructure

    ; Stream constructors (returns *SDL_IOStream, NULL on failure)
    Declare.i IOFromFile(Path.s, Mode.s)               ; mode = "r", "w", "r+", "rb", "wb", etc.
    Declare.i IOFromMem(*Mem, Size.q)                  ; read+write a memory block
    Declare.i IOFromConstMem(*Mem, Size.q)             ; read-only memory
    Declare.i IOFromDynamicMem()                       ; grows on write
    Declare.i OpenIO(*Interface.SDL_IOStreamInterface, *UserData)
    Declare.b CloseIO(*Context)

    ; Stream introspection
    Declare.l GetIOProperties(*Context)
    Declare.l GetIOStatus(*Context)
    Declare.q GetIOSize(*Context)

    ; Position
    Declare.q SeekIO(*Context, Offset.q, Whence.l)
    Declare.q TellIO(*Context)

    ; Raw read / write (returns bytes transferred; 0 = error or EOF; check GetIOStatus)
    Declare.q ReadIO(*Context, *Ptr, Size.q)
    Declare.q WriteIO(*Context, *Ptr, Size.q)
    Declare.b FlushIO(*Context)

    ; Whole-file convenience. LoadFile / LoadFile_IO allocate;
    ; caller must FreeMem the result.
    Declare.i LoadFile(Path.s, *OutSize)
    Declare.i LoadFile_IO(*Src, *OutSize, CloseIO.b)
    Declare.b SaveFile(Path.s, *Data, DataSize.q)
    Declare.b SaveFile_IO(*Src, *Data, DataSize.q, CloseIO.b)

    ; Typed reads - write the decoded value to the caller's *out_pointer.
    ; Each returns bool: TRUE = ok, FALSE = short read / EOF / error.
    Declare.b ReadU8(*Src, *OutByte)
    Declare.b ReadS8(*Src, *OutByte)
    Declare.b ReadU16LE(*Src, *OutWord)
    Declare.b ReadS16LE(*Src, *OutWord)
    Declare.b ReadU16BE(*Src, *OutWord)
    Declare.b ReadS16BE(*Src, *OutWord)
    Declare.b ReadU32LE(*Src, *OutLong)
    Declare.b ReadS32LE(*Src, *OutLong)
    Declare.b ReadU32BE(*Src, *OutLong)
    Declare.b ReadS32BE(*Src, *OutLong)
    Declare.b ReadU64LE(*Src, *OutQuad)
    Declare.b ReadS64LE(*Src, *OutQuad)
    Declare.b ReadU64BE(*Src, *OutQuad)
    Declare.b ReadS64BE(*Src, *OutQuad)

    ; Typed writes - take the value by value.
    Declare.b WriteU8(*Dst, Value.a)
    Declare.b WriteS8(*Dst, Value.b)
    Declare.b WriteU16LE(*Dst, Value.u)
    Declare.b WriteS16LE(*Dst, Value.w)
    Declare.b WriteU16BE(*Dst, Value.u)
    Declare.b WriteS16BE(*Dst, Value.w)
    Declare.b WriteU32LE(*Dst, Value.l)
    Declare.b WriteS32LE(*Dst, Value.l)
    Declare.b WriteU32BE(*Dst, Value.l)
    Declare.b WriteS32BE(*Dst, Value.l)
    Declare.b WriteU64LE(*Dst, Value.q)
    Declare.b WriteS64LE(*Dst, Value.q)
    Declare.b WriteU64BE(*Dst, Value.q)
    Declare.b WriteS64BE(*Dst, Value.q)

    ; Bonus: LoadWAV_IO - deferred from Audio Phase B because it needed IOStream.
    Declare.b LoadWAV_IO(*Src, CloseIO.b, *OutSpec.SDL_AudioSpec, *OutBuf, *OutLen)
    ;}

    ;{ Surface (SDL_surface.h - CPU pixel buffer)
    ; Lifecycle. CreateSurfaceFrom wraps user-owned pixels (caller still owns them).
    Declare.i CreateSurface(W.l, H.l, Format.l)
    Declare.i CreateSurfaceFrom(W.l, H.l, Format.l, *Pixels, Pitch.l)
    Declare   DestroySurface(*Surface)
    Declare.i DuplicateSurface(*Surface)

    ; BMP load + save (both file path and IOStream variants).
    Declare.i LoadBMP(Path.s)
    Declare.i LoadBMP_IO(*Src, CloseIO.b)
    Declare.b SaveBMP(*Surface.SDL_Surface, Path.s)
    Declare.b SaveBMP_IO(*Surface.SDL_Surface, *Dst, CloseIO.b)

    ; Locking - required for direct pixel access if SDL_MustLockSurface returns true.
    Declare.b LockSurface(*Surface)
    Declare   UnlockSurface(*Surface)
    Declare.b MustLockSurface(*Surface.SDL_Surface)   ; PB-side helper, no SDL call

    ; Single-pixel access (slow but convenient).
    Declare.b ReadSurfacePixel(*Surface, X.l, Y.l, *OutR, *OutG, *OutB, *OutA)
    Declare.b WriteSurfacePixel(*Surface, X.l, Y.l, R.a, G.a, B.a, A.a)

    ; Blits and fills.
    Declare.b BlitSurface(*Src, *SrcRect.SDL_Rect, *Dst, *DstRect.SDL_Rect)
    Declare.b BlitSurfaceScaled(*Src, *SrcRect.SDL_Rect, *Dst, *DstRect.SDL_Rect, ScaleMode.l)
    Declare.b StretchSurface(*Src, *SrcRect.SDL_Rect, *Dst, *DstRect.SDL_Rect, ScaleMode.l)
    Declare.b FillSurfaceRects(*Surface, *Rects.SDL_Rect, Count.l, MappedColor.l)
    Declare.b ClearSurface(*Surface, R.f, G.f, B.f, A.f)
    Declare.b FlipSurface(*Surface, Flip.l)

    ; Conversion / scaling (returns a NEW surface; caller destroys).
    Declare.i ConvertSurface(*Surface, Format.l)
    Declare.i ScaleSurface(*Surface, W.l, H.l, ScaleMode.l)

    ; Color key (transparent pixel value). MappedColor must be obtained from
    ; MapSurfaceRGB / MapSurfaceRGBA on the SAME surface.
    Declare.b SetSurfaceColorKey(*Surface, Enabled.b, MappedColor.l)
    Declare.b GetSurfaceColorKey(*Surface, *OutColor)
    Declare.b SurfaceHasColorKey(*Surface)

    ; Color / alpha modulation - multiplied into the source during blits.
    Declare.b SetSurfaceColorMod(*Surface, R.a, G.a, B.a)
    Declare.b GetSurfaceColorMod(*Surface, *OutR, *OutG, *OutB)
    Declare.b SetSurfaceAlphaMod(*Surface, Alpha.a)
    Declare.b GetSurfaceAlphaMod(*Surface, *OutAlpha)

    ; Blend mode per surface (affects blits).
    Declare.b SetSurfaceBlendMode(*Surface, BlendMode.l)
    Declare.b GetSurfaceBlendMode(*Surface, *OutBlendMode)
    ;}

    ;{ Filesystem (SDL_filesystem.h - selective: path utilities only)
    #SDL_PATHTYPE_NONE      = 0
    #SDL_PATHTYPE_FILE      = 1
    #SDL_PATHTYPE_DIRECTORY = 2
    #SDL_PATHTYPE_OTHER     = 3

    #SDL_ENUM_CONTINUE = 0      ; callback return: keep going
    #SDL_ENUM_SUCCESS  = 1      ; stop, return ok
    #SDL_ENUM_FAILURE  = 2      ; stop, return failure

    Structure SDL_PathInfo Align #PB_Structure_AlignC
        type.l                  ; SDL_PathType
        size.q                  ; Uint64 bytes
        create_time.q           ; SDL_Time (Sint64 nanoseconds since Unix epoch)
        modify_time.q
        access_time.q
    EndStructure

    ; Path queries
    Declare.s GetBasePath()                              ; SDL-owned; do NOT free
    Declare.s GetPrefPath(Org.s, App.s)                  ; SDL-allocated; wrapper frees
    ; PB reserves `GetCurrentDirectory`, so we ship this as GetCWD.
    Declare.s GetCWD()                                   ; SDL-allocated; wrapper frees
    Declare.b GetPathInfo(Path.s, *OutInfo.SDL_PathInfo)

    ; Directory enumeration. Callback signature (ProcedureC):
    ;   SDL_EnumerationResult cb(*userdata, dirname.p-utf8, fname.p-utf8)
    Declare.b EnumerateDirectory(Path.s, *Callback, *UserData)
    ;}

    ;{ Locale (SDL_locale.h - user's preferred languages)
    Structure SDL_Locale Align #PB_Structure_AlignC
        *language               ; const char * - ISO-639 code, never NULL
        *country                ; const char * - ISO-3166 code, may be NULL
    EndStructure

    ; Returns SDL_Locale ** (NULL-terminated array of pointers). Caller frees
    ; the *outer pointer* with FreeMem; the individual locale structs and their
    ; strings are part of the same single allocation.
    Declare.i GetPreferredLocales(*OutCount)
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

    PrototypeC.l Proto_GetNumVideoDrivers()
    PrototypeC.i Proto_GetVideoDriver(Index.l)
    PrototypeC.i Proto_GetCurrentVideoDriver()
    PrototypeC.i Proto_GetDisplays(*OutCount)
    PrototypeC.l Proto_GetPrimaryDisplay()
    PrototypeC.i Proto_GetDisplayName(DisplayID.l)
    PrototypeC.b Proto_GetDisplayBounds(DisplayID.l, *OutRect)
    PrototypeC.b Proto_GetDisplayUsableBounds(DisplayID.l, *OutRect)
    PrototypeC.i Proto_GetCurrentDisplayMode(DisplayID.l)
    PrototypeC.i Proto_GetDesktopDisplayMode(DisplayID.l)
    PrototypeC.l Proto_GetDisplayForWindow(*Window)
    PrototypeC.i Proto_CreateWindow(Title.p-utf8, W.l, H.l, Flags.q)
    PrototypeC   Proto_DestroyWindow(*Window)
    PrototypeC.i Proto_GetWindows(*OutCount)
    PrototypeC.l Proto_GetWindowID(*Window)
    PrototypeC.i Proto_GetWindowFromID(WindowID.l)
    PrototypeC.i Proto_GetWindowTitle(*Window)
    PrototypeC.b Proto_SetWindowTitle(*Window, Title.p-utf8)
    PrototypeC.b Proto_GetWindowSize(*Window, *OutW, *OutH)
    PrototypeC.b Proto_SetWindowSize(*Window, W.l, H.l)
    PrototypeC.b Proto_GetWindowSizeInPixels(*Window, *OutW, *OutH)
    PrototypeC.b Proto_GetWindowPosition(*Window, *OutX, *OutY)
    PrototypeC.b Proto_SetWindowPosition(*Window, X.l, Y.l)
    PrototypeC.q Proto_GetWindowFlags(*Window)
    PrototypeC.f Proto_GetWindowDisplayScale(*Window)
    PrototypeC.b Proto_ShowWindow(*Window)
    PrototypeC.b Proto_HideWindow(*Window)
    PrototypeC.b Proto_RaiseWindow(*Window)
    PrototypeC.b Proto_MaximizeWindow(*Window)
    PrototypeC.b Proto_MinimizeWindow(*Window)
    PrototypeC.b Proto_RestoreWindow(*Window)
    PrototypeC.b Proto_SetWindowResizable(*Window, Resizable.b)
    PrototypeC.b Proto_SetWindowFullscreen(*Window, Fullscreen.b)
    PrototypeC.b Proto_SetWindowBordered(*Window, Bordered.b)
    PrototypeC.i Proto_GetWindowSurface(*Window)
    PrototypeC.b Proto_UpdateWindowSurface(*Window)
    PrototypeC.b Proto_DestroyWindowSurface(*Window)
    PrototypeC.b Proto_FillSurfaceRect(*Surface, *Rect, MappedColor.l)
    PrototypeC.l Proto_MapSurfaceRGB(*Surface, R.b, G.b, B.b)
    PrototypeC.l Proto_MapSurfaceRGBA(*Surface, R.b, G.b, B.b, A.b)

    PrototypeC.l Proto_GetNumRenderDrivers()
    PrototypeC.i Proto_GetRenderDriver(Index.l)
    ; CreateRenderer: when Name is empty/null SDL must see NULL to auto-pick the best driver.
    ; Raw pointer here; the wrapper allocates a UTF-8 buffer only when Name is non-empty.
    PrototypeC.i Proto_CreateRenderer(*Window, *Name)
    PrototypeC.b Proto_CreateWindowAndRenderer(Title.p-utf8, W.l, H.l, WindowFlags.q, *OutWindow, *OutRenderer)
    PrototypeC.i Proto_CreateSoftwareRenderer(*Surface)
    PrototypeC   Proto_DestroyRenderer(*Renderer)
    PrototypeC.i Proto_GetRenderer(*Window)
    PrototypeC.i Proto_GetRenderWindow(*Renderer)
    PrototypeC.i Proto_GetRendererName(*Renderer)
    PrototypeC.l Proto_GetRendererProperties(*Renderer)
    PrototypeC.b Proto_FlushRenderer(*Renderer)
    PrototypeC.b Proto_SetRenderDrawColor(*Renderer, R.b, G.b, B.b, A.b)
    PrototypeC.b Proto_GetRenderDrawColor(*Renderer, *OutR, *OutG, *OutB, *OutA)
    PrototypeC.b Proto_SetRenderDrawBlendMode(*Renderer, BlendMode.l)
    PrototypeC.b Proto_GetRenderDrawBlendMode(*Renderer, *OutBlendMode)
    PrototypeC.b Proto_SetRenderVSync(*Renderer, VSync.l)
    PrototypeC.b Proto_GetRenderVSync(*Renderer, *OutVSync)
    PrototypeC.b Proto_RenderClear(*Renderer)
    PrototypeC.b Proto_RenderPresent(*Renderer)
    PrototypeC.b Proto_RenderPoint(*Renderer, X.f, Y.f)
    PrototypeC.b Proto_RenderPoints(*Renderer, *Points, Count.l)
    PrototypeC.b Proto_RenderLine(*Renderer, X1.f, Y1.f, X2.f, Y2.f)
    PrototypeC.b Proto_RenderLines(*Renderer, *Points, Count.l)
    PrototypeC.b Proto_RenderRect(*Renderer, *Rect)
    PrototypeC.b Proto_RenderRects(*Renderer, *Rects, Count.l)
    PrototypeC.b Proto_RenderFillRect(*Renderer, *Rect)
    PrototypeC.b Proto_RenderFillRects(*Renderer, *Rects, Count.l)
    PrototypeC.b Proto_RenderDebugText(*Renderer, X.f, Y.f, Str.p-utf8)
    PrototypeC.b Proto_SetRenderViewport(*Renderer, *Rect)
    PrototypeC.b Proto_GetRenderViewport(*Renderer, *OutRect)
    PrototypeC.b Proto_RenderViewportSet(*Renderer)
    PrototypeC.b Proto_SetRenderClipRect(*Renderer, *Rect)
    PrototypeC.b Proto_GetRenderClipRect(*Renderer, *OutRect)
    PrototypeC.b Proto_RenderClipEnabled(*Renderer)
    PrototypeC.b Proto_SetRenderScale(*Renderer, ScaleX.f, ScaleY.f)
    PrototypeC.b Proto_GetRenderScale(*Renderer, *OutScaleX, *OutScaleY)
    PrototypeC.b Proto_SetRenderLogicalPresentation(*Renderer, W.l, H.l, Mode.l)
    PrototypeC.b Proto_GetRenderLogicalPresentation(*Renderer, *OutW, *OutH, *OutMode)
    PrototypeC.b Proto_GetRenderOutputSize(*Renderer, *OutW, *OutH)
    PrototypeC.b Proto_GetCurrentRenderOutputSize(*Renderer, *OutW, *OutH)
    PrototypeC.b Proto_RenderCoordinatesFromWindow(*Renderer, WinX.f, WinY.f, *OutX, *OutY)
    PrototypeC.b Proto_RenderCoordinatesToWindow(*Renderer, X.f, Y.f, *OutWinX, *OutWinY)
    PrototypeC.b Proto_ConvertEventToRenderCoordinates(*Renderer, *Event)
    PrototypeC.b Proto_SetRenderTarget(*Renderer, *Texture)
    PrototypeC.i Proto_GetRenderTarget(*Renderer)
    PrototypeC.i Proto_RenderReadPixels(*Renderer, *Rect)
    PrototypeC.i Proto_CreateTexture(*Renderer, PixelFormat.l, Access.l, W.l, H.l)
    PrototypeC.i Proto_CreateTextureFromSurface(*Renderer, *Surface)
    PrototypeC   Proto_DestroyTexture(*Texture)
    PrototypeC.b Proto_GetTextureSize(*Texture, *OutW, *OutH)
    PrototypeC.l Proto_GetTextureProperties(*Texture)
    PrototypeC.i Proto_GetRendererFromTexture(*Texture)
    PrototypeC.b Proto_SetTextureBlendMode(*Texture, BlendMode.l)
    PrototypeC.b Proto_GetTextureBlendMode(*Texture, *OutBlendMode)
    PrototypeC.b Proto_SetTextureAlphaMod(*Texture, Alpha.b)
    PrototypeC.b Proto_GetTextureAlphaMod(*Texture, *OutAlpha)
    PrototypeC.b Proto_SetTextureColorMod(*Texture, R.b, G.b, B.b)
    PrototypeC.b Proto_GetTextureColorMod(*Texture, *OutR, *OutG, *OutB)
    PrototypeC.b Proto_SetTextureScaleMode(*Texture, ScaleMode.l)
    PrototypeC.b Proto_GetTextureScaleMode(*Texture, *OutScaleMode)
    PrototypeC.b Proto_SetRenderTextureAddressMode(*Renderer, UMode.l, VMode.l)
    PrototypeC.b Proto_GetRenderTextureAddressMode(*Renderer, *OutUMode, *OutVMode)
    PrototypeC.b Proto_UpdateTexture(*Texture, *Rect, *Pixels, Pitch.l)
    PrototypeC.b Proto_LockTexture(*Texture, *Rect, *OutPixelsPtr, *OutPitch)
    PrototypeC.b Proto_LockTextureToSurface(*Texture, *Rect, *OutSurfacePtr)
    PrototypeC   Proto_UnlockTexture(*Texture)
    PrototypeC.b Proto_RenderTexture(*Renderer, *Texture, *SrcRect, *DstRect)
    PrototypeC.b Proto_RenderTextureRotated(*Renderer, *Texture, *SrcRect, *DstRect, Angle.d, *Center, Flip.l)
    PrototypeC.b Proto_RenderTextureTiled(*Renderer, *Texture, *SrcRect, Scale.f, *DstRect)
    PrototypeC.b Proto_RenderTextureAffine(*Renderer, *Texture, *SrcRect, *Origin, *Right, *Down)

    ; Audio (Phase A)
    PrototypeC.l Proto_GetNumAudioDrivers()
    PrototypeC.i Proto_GetAudioDriver(Index.l)
    PrototypeC.i Proto_GetCurrentAudioDriver()
    PrototypeC.i Proto_GetAudioPlaybackDevices(*OutCount)
    PrototypeC.i Proto_GetAudioDeviceName(DeviceID.l)
    PrototypeC.i Proto_OpenAudioDeviceStream(DeviceID.l, *Spec, *Callback, *UserData)
    PrototypeC   Proto_DestroyAudioStream(*Stream)
    PrototypeC.l Proto_GetAudioStreamDevice(*Stream)
    PrototypeC.b Proto_PutAudioStreamData(*Stream, *Buf, Len.l)
    PrototypeC.l Proto_GetAudioStreamQueued(*Stream)
    PrototypeC.b Proto_FlushAudioStream(*Stream)
    PrototypeC.b Proto_PauseAudioStreamDevice(*Stream)
    PrototypeC.b Proto_ResumeAudioStreamDevice(*Stream)
    PrototypeC.b Proto_AudioStreamDevicePaused(*Stream)
    ; LoadWAV's path can't be NULL; safe to use p-utf8 (lifetime ends after call).
    PrototypeC.b Proto_LoadWAV(Path.p-utf8, *OutSpec, *OutBuf, *OutLen)
    PrototypeC.b Proto_ConvertAudioSamples(*SrcSpec, *SrcData, SrcLen.l, *DstSpec, *OutBuf, *OutLen)
    PrototypeC.l Proto_GetSilenceValueForFormat(Format.l)
    PrototypeC.i Proto_GetAudioFormatName(Format.l)

    ; Audio Phase C
    PrototypeC.l Proto_OpenAudioDevice(DeviceID.l, *Spec)
    PrototypeC   Proto_CloseAudioDevice(DeviceID.l)
    PrototypeC.b Proto_IsAudioDevicePhysical(DeviceID.l)
    PrototypeC.b Proto_IsAudioDevicePlayback(DeviceID.l)
    PrototypeC.i Proto_CreateAudioStream(*SrcSpec, *DstSpec)
    PrototypeC.b Proto_BindAudioStream(DeviceID.l, *Stream)
    PrototypeC.b Proto_BindAudioStreams(DeviceID.l, *StreamsArray, NumStreams.l)
    PrototypeC   Proto_UnbindAudioStream(*Stream)
    PrototypeC   Proto_UnbindAudioStreams(*StreamsArray, NumStreams.l)
    PrototypeC.b Proto_GetAudioStreamFormat(*Stream, *OutSrcSpec, *OutDstSpec)
    PrototypeC.b Proto_SetAudioStreamFormat(*Stream, *SrcSpec, *DstSpec)
    PrototypeC.f Proto_GetAudioStreamFrequencyRatio(*Stream)
    PrototypeC.b Proto_SetAudioStreamFrequencyRatio(*Stream, Ratio.f)
    PrototypeC.f Proto_GetAudioDeviceGain(DeviceID.l)
    PrototypeC.b Proto_SetAudioDeviceGain(DeviceID.l, Gain.f)
    PrototypeC.f Proto_GetAudioStreamGain(*Stream)
    PrototypeC.b Proto_SetAudioStreamGain(*Stream, Gain.f)
    PrototypeC.b Proto_MixAudio(*Dst, *Src, Format.l, Len.l, Volume.f)
    PrototypeC.l Proto_GetAudioStreamProperties(*Stream)

    ; Audio Phase D
    PrototypeC.i Proto_GetAudioRecordingDevices(*OutCount)
    PrototypeC.i Proto_GetAudioDeviceChannelMap(DeviceID.l, *OutCount)
    PrototypeC.i Proto_GetAudioStreamInputChannelMap(*Stream, *OutCount)
    PrototypeC.b Proto_SetAudioStreamInputChannelMap(*Stream, *ChMap, Count.l)
    PrototypeC.i Proto_GetAudioStreamOutputChannelMap(*Stream, *OutCount)
    PrototypeC.b Proto_SetAudioStreamOutputChannelMap(*Stream, *ChMap, Count.l)
    PrototypeC.b Proto_LockAudioStream(*Stream)
    PrototypeC.b Proto_UnlockAudioStream(*Stream)
    PrototypeC.b Proto_ClearAudioStream(*Stream)
    PrototypeC.b Proto_SetAudioStreamGetCallback(*Stream, *Callback, *UserData)
    PrototypeC.b Proto_SetAudioStreamPutCallback(*Stream, *Callback, *UserData)
    PrototypeC.b Proto_SetAudioPostmixCallback(DeviceID.l, *Callback, *UserData)

    ; Timer
    PrototypeC.q Proto_GetTicks()
    PrototypeC.q Proto_GetTicksNS()
    PrototypeC.q Proto_GetPerformanceCounter()
    PrototypeC.q Proto_GetPerformanceFrequency()
    PrototypeC   Proto_Delay(Ms.l)
    PrototypeC   Proto_DelayNS(Ns.q)
    PrototypeC   Proto_DelayPrecise(Ns.q)
    PrototypeC.l Proto_AddTimer(Interval.l, *Callback, *UserData)
    PrototypeC.l Proto_AddTimerNS(Interval.q, *Callback, *UserData)
    PrototypeC.b Proto_RemoveTimer(TimerID.l)

    ; IOStream
    PrototypeC.i Proto_IOFromFile(Path.p-utf8, Mode.p-utf8)
    PrototypeC.i Proto_IOFromMem(*Mem, Size.q)
    PrototypeC.i Proto_IOFromConstMem(*Mem, Size.q)
    PrototypeC.i Proto_IOFromDynamicMem()
    PrototypeC.i Proto_OpenIO(*Interface, *UserData)
    PrototypeC.b Proto_CloseIO(*Context)
    PrototypeC.l Proto_GetIOProperties(*Context)
    PrototypeC.l Proto_GetIOStatus(*Context)
    PrototypeC.q Proto_GetIOSize(*Context)
    PrototypeC.q Proto_SeekIO(*Context, Offset.q, Whence.l)
    PrototypeC.q Proto_TellIO(*Context)
    PrototypeC.q Proto_ReadIO(*Context, *Ptr, Size.q)
    PrototypeC.q Proto_WriteIO(*Context, *Ptr, Size.q)
    PrototypeC.b Proto_FlushIO(*Context)
    PrototypeC.i Proto_LoadFile(Path.p-utf8, *OutSize)
    PrototypeC.i Proto_LoadFile_IO(*Src, *OutSize, CloseIO.b)
    PrototypeC.b Proto_SaveFile(Path.p-utf8, *Data, DataSize.q)
    PrototypeC.b Proto_SaveFile_IO(*Src, *Data, DataSize.q, CloseIO.b)
    PrototypeC.b Proto_ReadU8(*Src, *Out)
    PrototypeC.b Proto_ReadS8(*Src, *Out)
    PrototypeC.b Proto_ReadU16LE(*Src, *Out)
    PrototypeC.b Proto_ReadS16LE(*Src, *Out)
    PrototypeC.b Proto_ReadU16BE(*Src, *Out)
    PrototypeC.b Proto_ReadS16BE(*Src, *Out)
    PrototypeC.b Proto_ReadU32LE(*Src, *Out)
    PrototypeC.b Proto_ReadS32LE(*Src, *Out)
    PrototypeC.b Proto_ReadU32BE(*Src, *Out)
    PrototypeC.b Proto_ReadS32BE(*Src, *Out)
    PrototypeC.b Proto_ReadU64LE(*Src, *Out)
    PrototypeC.b Proto_ReadS64LE(*Src, *Out)
    PrototypeC.b Proto_ReadU64BE(*Src, *Out)
    PrototypeC.b Proto_ReadS64BE(*Src, *Out)
    PrototypeC.b Proto_WriteU8(*Dst, Value.a)
    PrototypeC.b Proto_WriteS8(*Dst, Value.b)
    PrototypeC.b Proto_WriteU16LE(*Dst, Value.u)
    PrototypeC.b Proto_WriteS16LE(*Dst, Value.w)
    PrototypeC.b Proto_WriteU16BE(*Dst, Value.u)
    PrototypeC.b Proto_WriteS16BE(*Dst, Value.w)
    PrototypeC.b Proto_WriteU32LE(*Dst, Value.l)
    PrototypeC.b Proto_WriteS32LE(*Dst, Value.l)
    PrototypeC.b Proto_WriteU32BE(*Dst, Value.l)
    PrototypeC.b Proto_WriteS32BE(*Dst, Value.l)
    PrototypeC.b Proto_WriteU64LE(*Dst, Value.q)
    PrototypeC.b Proto_WriteS64LE(*Dst, Value.q)
    PrototypeC.b Proto_WriteU64BE(*Dst, Value.q)
    PrototypeC.b Proto_WriteS64BE(*Dst, Value.q)
    PrototypeC.b Proto_LoadWAV_IO(*Src, CloseIO.b, *OutSpec, *OutBuf, *OutLen)

    ; Surface
    PrototypeC.i Proto_CreateSurface(W.l, H.l, Format.l)
    PrototypeC.i Proto_CreateSurfaceFrom(W.l, H.l, Format.l, *Pixels, Pitch.l)
    PrototypeC   Proto_DestroySurface(*Surface)
    PrototypeC.i Proto_DuplicateSurface(*Surface)
    PrototypeC.i Proto_LoadBMP(Path.p-utf8)
    PrototypeC.i Proto_LoadBMP_IO(*Src, CloseIO.b)
    PrototypeC.b Proto_SaveBMP(*Surface, Path.p-utf8)
    PrototypeC.b Proto_SaveBMP_IO(*Surface, *Dst, CloseIO.b)
    PrototypeC.b Proto_LockSurface(*Surface)
    PrototypeC   Proto_UnlockSurface(*Surface)
    PrototypeC.b Proto_ReadSurfacePixel(*Surface, X.l, Y.l, *OutR, *OutG, *OutB, *OutA)
    PrototypeC.b Proto_WriteSurfacePixel(*Surface, X.l, Y.l, R.a, G.a, B.a, A.a)
    PrototypeC.b Proto_BlitSurface(*Src, *SrcRect, *Dst, *DstRect)
    PrototypeC.b Proto_BlitSurfaceScaled(*Src, *SrcRect, *Dst, *DstRect, ScaleMode.l)
    PrototypeC.b Proto_StretchSurface(*Src, *SrcRect, *Dst, *DstRect, ScaleMode.l)
    PrototypeC.b Proto_FillSurfaceRects(*Surface, *Rects, Count.l, MappedColor.l)
    PrototypeC.b Proto_ClearSurface(*Surface, R.f, G.f, B.f, A.f)
    PrototypeC.b Proto_FlipSurface(*Surface, Flip.l)
    PrototypeC.i Proto_ConvertSurface(*Surface, Format.l)
    PrototypeC.i Proto_ScaleSurface(*Surface, W.l, H.l, ScaleMode.l)
    PrototypeC.b Proto_SetSurfaceColorKey(*Surface, Enabled.b, MappedColor.l)
    PrototypeC.b Proto_GetSurfaceColorKey(*Surface, *OutColor)
    PrototypeC.b Proto_SurfaceHasColorKey(*Surface)
    PrototypeC.b Proto_SetSurfaceColorMod(*Surface, R.a, G.a, B.a)
    PrototypeC.b Proto_GetSurfaceColorMod(*Surface, *OutR, *OutG, *OutB)
    PrototypeC.b Proto_SetSurfaceAlphaMod(*Surface, Alpha.a)
    PrototypeC.b Proto_GetSurfaceAlphaMod(*Surface, *OutAlpha)
    PrototypeC.b Proto_SetSurfaceBlendMode(*Surface, BlendMode.l)
    PrototypeC.b Proto_GetSurfaceBlendMode(*Surface, *OutBlendMode)

    ; Filesystem (selective)
    PrototypeC.i Proto_GetBasePath()
    PrototypeC.i Proto_GetPrefPath(Org.p-utf8, App.p-utf8)
    PrototypeC.i Proto_GetCurrentDirectory()
    PrototypeC.b Proto_GetPathInfo(Path.p-utf8, *OutInfo)
    PrototypeC.b Proto_EnumerateDirectory(Path.p-utf8, *Callback, *UserData)

    ; Locale
    PrototypeC.i Proto_GetPreferredLocales(*OutCount)

    PrototypeC.l Proto_GetNumGPUDrivers()
    PrototypeC.i Proto_GetGPUDriver(Index.l)
    ; CreateGPUDevice: same NULL-vs-empty-string concern as CreateRenderer.
    PrototypeC.i Proto_CreateGPUDevice(FormatFlags.l, DebugMode.b, *Name)
    PrototypeC.i Proto_CreateGPUDeviceWithProperties(Props.l)
    PrototypeC   Proto_DestroyGPUDevice(*Device)
    PrototypeC.i Proto_GetGPUDeviceDriver(*Device)
    PrototypeC.l Proto_GetGPUDeviceProperties(*Device)
    PrototypeC.l Proto_GetGPUShaderFormats(*Device)
    PrototypeC.b Proto_ClaimWindowForGPUDevice(*Device, *Window)
    PrototypeC   Proto_ReleaseWindowFromGPUDevice(*Device, *Window)
    PrototypeC.b Proto_WindowSupportsGPUPresentMode(*Device, *Window, PresentMode.l)
    PrototypeC.b Proto_WindowSupportsGPUSwapchainComposition(*Device, *Window, Composition.l)
    PrototypeC.l Proto_GetGPUSwapchainTextureFormat(*Device, *Window)
    PrototypeC.b Proto_SetGPUSwapchainParameters(*Device, *Window, Composition.l, PresentMode.l)
    PrototypeC.b Proto_SetGPUAllowedFramesInFlight(*Device, AllowedFramesInFlight.l)
    PrototypeC.b Proto_WaitForGPUSwapchain(*Device, *Window)
    PrototypeC.i Proto_AcquireGPUCommandBuffer(*Device)
    PrototypeC.b Proto_AcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
    PrototypeC.b Proto_WaitAndAcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
    PrototypeC.b Proto_SubmitGPUCommandBuffer(*CommandBuffer)
    PrototypeC.i Proto_SubmitGPUCommandBufferAndAcquireFence(*CommandBuffer)
    PrototypeC.b Proto_CancelGPUCommandBuffer(*CommandBuffer)
    PrototypeC.i Proto_BeginGPURenderPass(*CommandBuffer, *ColorTargets, NumColorTargets.l, *DepthStencilTarget)
    PrototypeC   Proto_EndGPURenderPass(*RenderPass)
    PrototypeC   Proto_SetGPUViewport(*RenderPass, *Viewport)
    PrototypeC   Proto_SetGPUScissor(*RenderPass, *Scissor)
    PrototypeC.b Proto_WaitForGPUFences(*Device, WaitAll.b, *Fences, NumFences.l)
    PrototypeC.b Proto_QueryGPUFence(*Device, *Fence)
    PrototypeC   Proto_ReleaseGPUFence(*Device, *Fence)
    PrototypeC.b Proto_WaitForGPUIdle(*Device)
    PrototypeC.l Proto_GetGPUTextureFormatFromPixelFormat(PixelFormat.l)
    PrototypeC.l Proto_GetPixelFormatFromGPUTextureFormat(TextureFormat.l)

    PrototypeC.i Proto_CreateGPUShader(*Device, *CreateInfo)
    PrototypeC   Proto_ReleaseGPUShader(*Device, *Shader)
    PrototypeC.i Proto_CreateGPUGraphicsPipeline(*Device, *CreateInfo)
    PrototypeC   Proto_ReleaseGPUGraphicsPipeline(*Device, *Pipeline)
    PrototypeC.i Proto_CreateGPUBuffer(*Device, *CreateInfo)
    PrototypeC   Proto_ReleaseGPUBuffer(*Device, *Buffer)
    PrototypeC   Proto_SetGPUBufferName(*Device, *Buffer, Name.p-utf8)
    PrototypeC.i Proto_CreateGPUTransferBuffer(*Device, *CreateInfo)
    PrototypeC   Proto_ReleaseGPUTransferBuffer(*Device, *TransferBuffer)
    PrototypeC.i Proto_MapGPUTransferBuffer(*Device, *TransferBuffer, Cycle.b)
    PrototypeC   Proto_UnmapGPUTransferBuffer(*Device, *TransferBuffer)
    PrototypeC.i Proto_BeginGPUCopyPass(*CommandBuffer)
    PrototypeC   Proto_EndGPUCopyPass(*CopyPass)
    PrototypeC   Proto_UploadToGPUBuffer(*CopyPass, *Source, *Destination, Cycle.b)
    PrototypeC   Proto_BindGPUGraphicsPipeline(*RenderPass, *Pipeline)
    PrototypeC   Proto_BindGPUVertexBuffers(*RenderPass, FirstSlot.l, *Bindings, NumBindings.l)
    PrototypeC   Proto_DrawGPUPrimitives(*RenderPass, NumVertices.l, NumInstances.l, FirstVertex.l, FirstInstance.l)

    PrototypeC.i Proto_CreateGPUTexture(*Device, *CreateInfo)
    PrototypeC   Proto_ReleaseGPUTexture(*Device, *Texture)
    PrototypeC   Proto_SetGPUTextureName(*Device, *Texture, Name.p-utf8)
    PrototypeC.l Proto_CalculateGPUTextureFormatSize(Format.l, Width.l, Height.l, DepthOrLayerCount.l)
    PrototypeC.i Proto_CreateGPUSampler(*Device, *CreateInfo)
    PrototypeC   Proto_ReleaseGPUSampler(*Device, *Sampler)
    PrototypeC   Proto_UploadToGPUTexture(*CopyPass, *Source, *Destination, Cycle.b)
    PrototypeC   Proto_DownloadFromGPUTexture(*CopyPass, *Source, *Destination)
    PrototypeC   Proto_BlitGPUTexture(*CommandBuffer, *Info)
    PrototypeC   Proto_GenerateMipmapsForGPUTexture(*CommandBuffer, *Texture)
    PrototypeC   Proto_BindGPUVertexSamplers(*RenderPass, FirstSlot.l, *Bindings, NumBindings.l)
    PrototypeC   Proto_BindGPUFragmentSamplers(*RenderPass, FirstSlot.l, *Bindings, NumBindings.l)
    PrototypeC   Proto_BindGPUVertexStorageBuffers(*RenderPass, FirstSlot.l, *StorageBuffers, NumBindings.l)
    PrototypeC   Proto_BindGPUFragmentStorageBuffers(*RenderPass, FirstSlot.l, *StorageBuffers, NumBindings.l)
    PrototypeC   Proto_BindGPUVertexStorageTextures(*RenderPass, FirstSlot.l, *StorageTextures, NumBindings.l)
    PrototypeC   Proto_BindGPUFragmentStorageTextures(*RenderPass, FirstSlot.l, *StorageTextures, NumBindings.l)
    PrototypeC   Proto_BindGPUIndexBuffer(*RenderPass, *Binding, IndexElementSize.l)
    PrototypeC   Proto_DrawGPUIndexedPrimitives(*RenderPass, NumIndices.l, NumInstances.l, FirstIndex.l, VertexOffset.l, FirstInstance.l)

    PrototypeC   Proto_PushGPUVertexUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
    PrototypeC   Proto_PushGPUFragmentUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
    PrototypeC   Proto_PushGPUComputeUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
    PrototypeC.i Proto_CreateGPUComputePipeline(*Device, *CreateInfo)
    PrototypeC   Proto_ReleaseGPUComputePipeline(*Device, *Pipeline)
    PrototypeC.i Proto_BeginGPUComputePass(*CommandBuffer, *StorageTextureBindings, NumTextureBindings.l, *StorageBufferBindings, NumBufferBindings.l)
    PrototypeC   Proto_EndGPUComputePass(*ComputePass)
    PrototypeC   Proto_BindGPUComputePipeline(*ComputePass, *Pipeline)
    PrototypeC   Proto_DispatchGPUCompute(*ComputePass, GroupCountX.l, GroupCountY.l, GroupCountZ.l)
    PrototypeC   Proto_DispatchGPUComputeIndirect(*ComputePass, *Buffer, Offset.l)
    PrototypeC   Proto_BindGPUComputeStorageBuffers(*ComputePass, FirstSlot.l, *StorageBuffers, NumBindings.l)
    PrototypeC   Proto_BindGPUComputeStorageTextures(*ComputePass, FirstSlot.l, *StorageTextures, NumBindings.l)

    ; Phase 3E - capability queries + render-pass state setters
    ; Name can be NULL (no driver pin) so the wrapper passes a raw pointer.
    PrototypeC.b Proto_GPUSupportsShaderFormats(FormatFlags.l, *Name)
    PrototypeC.b Proto_GPUSupportsProperties(Props.l)
    PrototypeC.b Proto_GPUTextureSupportsFormat(*Device, Format.l, Type.l, Usage.l)
    PrototypeC.b Proto_GPUTextureSupportsSampleCount(*Device, Format.l, SampleCount.l)
    PrototypeC.l Proto_GPUTextureFormatTexelBlockSize(Format.l)
    PrototypeC   Proto_SetGPUStencilReference(*RenderPass, Reference.a)
    ; SDL_FColor is 16 bytes; Win64 ABI passes it by hidden pointer, so we
    ; declare the C parameter as a pointer here and let the wrapper pass @struct.
    PrototypeC   Proto_SetGPUBlendConstants(*RenderPass, *BlendConstants)

    ; Phase 3F mop-up
    PrototypeC   Proto_DownloadFromGPUBuffer(*CopyPass, *Source, *Destination)
    PrototypeC   Proto_CopyGPUBufferToBuffer(*CopyPass, *Source, *Destination, Size.l, Cycle.b)
    PrototypeC   Proto_CopyGPUTextureToTexture(*CopyPass, *Source, *Destination, W.l, H.l, D.l, Cycle.b)
    PrototypeC   Proto_DrawGPUPrimitivesIndirect(*RenderPass, *Buffer, Offset.l, DrawCount.l)
    PrototypeC   Proto_DrawGPUIndexedPrimitivesIndirect(*RenderPass, *Buffer, Offset.l, DrawCount.l)
    PrototypeC   Proto_BindGPUComputeSamplers(*ComputePass, FirstSlot.l, *Bindings, NumBindings.l)
    ; Debug-label name strings are read only during the call, so p-utf8's
    ; lifetime-bound temp buffer is safe here.
    PrototypeC   Proto_PushGPUDebugGroup(*CommandBuffer, Name.p-utf8)
    PrototypeC   Proto_PopGPUDebugGroup(*CommandBuffer)
    PrototypeC   Proto_InsertGPUDebugLabel(*CommandBuffer, Text.p-utf8)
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

    Global pGetNumVideoDrivers.Proto_GetNumVideoDrivers
    Global pGetVideoDriver.Proto_GetVideoDriver
    Global pGetCurrentVideoDriver.Proto_GetCurrentVideoDriver
    Global pGetDisplays.Proto_GetDisplays
    Global pGetPrimaryDisplay.Proto_GetPrimaryDisplay
    Global pGetDisplayName.Proto_GetDisplayName
    Global pGetDisplayBounds.Proto_GetDisplayBounds
    Global pGetDisplayUsableBounds.Proto_GetDisplayUsableBounds
    Global pGetCurrentDisplayMode.Proto_GetCurrentDisplayMode
    Global pGetDesktopDisplayMode.Proto_GetDesktopDisplayMode
    Global pGetDisplayForWindow.Proto_GetDisplayForWindow
    Global pCreateWindow.Proto_CreateWindow
    Global pDestroyWindow.Proto_DestroyWindow
    Global pGetWindows.Proto_GetWindows
    Global pGetWindowID.Proto_GetWindowID
    Global pGetWindowFromID.Proto_GetWindowFromID
    Global pGetWindowTitle.Proto_GetWindowTitle
    Global pSetWindowTitle.Proto_SetWindowTitle
    Global pGetWindowSize.Proto_GetWindowSize
    Global pSetWindowSize.Proto_SetWindowSize
    Global pGetWindowSizeInPixels.Proto_GetWindowSizeInPixels
    Global pGetWindowPosition.Proto_GetWindowPosition
    Global pSetWindowPosition.Proto_SetWindowPosition
    Global pGetWindowFlags.Proto_GetWindowFlags
    Global pGetWindowDisplayScale.Proto_GetWindowDisplayScale
    Global pShowWindow.Proto_ShowWindow
    Global pHideWindow.Proto_HideWindow
    Global pRaiseWindow.Proto_RaiseWindow
    Global pMaximizeWindow.Proto_MaximizeWindow
    Global pMinimizeWindow.Proto_MinimizeWindow
    Global pRestoreWindow.Proto_RestoreWindow
    Global pSetWindowResizable.Proto_SetWindowResizable
    Global pSetWindowFullscreen.Proto_SetWindowFullscreen
    Global pSetWindowBordered.Proto_SetWindowBordered
    Global pGetWindowSurface.Proto_GetWindowSurface
    Global pUpdateWindowSurface.Proto_UpdateWindowSurface
    Global pDestroyWindowSurface.Proto_DestroyWindowSurface
    Global pFillSurfaceRect.Proto_FillSurfaceRect
    Global pMapSurfaceRGB.Proto_MapSurfaceRGB
    Global pMapSurfaceRGBA.Proto_MapSurfaceRGBA

    Global pGetNumRenderDrivers.Proto_GetNumRenderDrivers
    Global pGetRenderDriver.Proto_GetRenderDriver
    Global pCreateRenderer.Proto_CreateRenderer
    Global pCreateWindowAndRenderer.Proto_CreateWindowAndRenderer
    Global pCreateSoftwareRenderer.Proto_CreateSoftwareRenderer
    Global pDestroyRenderer.Proto_DestroyRenderer
    Global pGetRenderer.Proto_GetRenderer
    Global pGetRenderWindow.Proto_GetRenderWindow
    Global pGetRendererName.Proto_GetRendererName
    Global pGetRendererProperties.Proto_GetRendererProperties
    Global pFlushRenderer.Proto_FlushRenderer
    Global pSetRenderDrawColor.Proto_SetRenderDrawColor
    Global pGetRenderDrawColor.Proto_GetRenderDrawColor
    Global pSetRenderDrawBlendMode.Proto_SetRenderDrawBlendMode
    Global pGetRenderDrawBlendMode.Proto_GetRenderDrawBlendMode
    Global pSetRenderVSync.Proto_SetRenderVSync
    Global pGetRenderVSync.Proto_GetRenderVSync
    Global pRenderClear.Proto_RenderClear
    Global pRenderPresent.Proto_RenderPresent
    Global pRenderPoint.Proto_RenderPoint
    Global pRenderPoints.Proto_RenderPoints
    Global pRenderLine.Proto_RenderLine
    Global pRenderLines.Proto_RenderLines
    Global pRenderRect.Proto_RenderRect
    Global pRenderRects.Proto_RenderRects
    Global pRenderFillRect.Proto_RenderFillRect
    Global pRenderFillRects.Proto_RenderFillRects
    Global pRenderDebugText.Proto_RenderDebugText
    Global pSetRenderViewport.Proto_SetRenderViewport
    Global pGetRenderViewport.Proto_GetRenderViewport
    Global pRenderViewportSet.Proto_RenderViewportSet
    Global pSetRenderClipRect.Proto_SetRenderClipRect
    Global pGetRenderClipRect.Proto_GetRenderClipRect
    Global pRenderClipEnabled.Proto_RenderClipEnabled
    Global pSetRenderScale.Proto_SetRenderScale
    Global pGetRenderScale.Proto_GetRenderScale
    Global pSetRenderLogicalPresentation.Proto_SetRenderLogicalPresentation
    Global pGetRenderLogicalPresentation.Proto_GetRenderLogicalPresentation
    Global pGetRenderOutputSize.Proto_GetRenderOutputSize
    Global pGetCurrentRenderOutputSize.Proto_GetCurrentRenderOutputSize
    Global pRenderCoordinatesFromWindow.Proto_RenderCoordinatesFromWindow
    Global pRenderCoordinatesToWindow.Proto_RenderCoordinatesToWindow
    Global pConvertEventToRenderCoordinates.Proto_ConvertEventToRenderCoordinates
    Global pSetRenderTarget.Proto_SetRenderTarget
    Global pGetRenderTarget.Proto_GetRenderTarget
    Global pRenderReadPixels.Proto_RenderReadPixels
    Global pCreateTexture.Proto_CreateTexture
    Global pCreateTextureFromSurface.Proto_CreateTextureFromSurface
    Global pDestroyTexture.Proto_DestroyTexture
    Global pGetTextureSize.Proto_GetTextureSize
    Global pGetTextureProperties.Proto_GetTextureProperties
    Global pGetRendererFromTexture.Proto_GetRendererFromTexture
    Global pSetTextureBlendMode.Proto_SetTextureBlendMode
    Global pGetTextureBlendMode.Proto_GetTextureBlendMode
    Global pSetTextureAlphaMod.Proto_SetTextureAlphaMod
    Global pGetTextureAlphaMod.Proto_GetTextureAlphaMod
    Global pSetTextureColorMod.Proto_SetTextureColorMod
    Global pGetTextureColorMod.Proto_GetTextureColorMod
    Global pSetTextureScaleMode.Proto_SetTextureScaleMode
    Global pGetTextureScaleMode.Proto_GetTextureScaleMode
    Global pSetRenderTextureAddressMode.Proto_SetRenderTextureAddressMode
    Global pGetRenderTextureAddressMode.Proto_GetRenderTextureAddressMode
    Global pUpdateTexture.Proto_UpdateTexture
    Global pLockTexture.Proto_LockTexture
    Global pLockTextureToSurface.Proto_LockTextureToSurface
    Global pUnlockTexture.Proto_UnlockTexture
    Global pRenderTexture.Proto_RenderTexture
    Global pRenderTextureRotated.Proto_RenderTextureRotated
    Global pRenderTextureTiled.Proto_RenderTextureTiled
    Global pRenderTextureAffine.Proto_RenderTextureAffine

    Global pGetNumAudioDrivers.Proto_GetNumAudioDrivers
    Global pGetAudioDriver.Proto_GetAudioDriver
    Global pGetCurrentAudioDriver.Proto_GetCurrentAudioDriver
    Global pGetAudioPlaybackDevices.Proto_GetAudioPlaybackDevices
    Global pGetAudioDeviceName.Proto_GetAudioDeviceName
    Global pOpenAudioDeviceStream.Proto_OpenAudioDeviceStream
    Global pDestroyAudioStream.Proto_DestroyAudioStream
    Global pGetAudioStreamDevice.Proto_GetAudioStreamDevice
    Global pPutAudioStreamData.Proto_PutAudioStreamData
    Global pGetAudioStreamQueued.Proto_GetAudioStreamQueued
    Global pFlushAudioStream.Proto_FlushAudioStream
    Global pPauseAudioStreamDevice.Proto_PauseAudioStreamDevice
    Global pResumeAudioStreamDevice.Proto_ResumeAudioStreamDevice
    Global pAudioStreamDevicePaused.Proto_AudioStreamDevicePaused
    Global pLoadWAV.Proto_LoadWAV
    Global pConvertAudioSamples.Proto_ConvertAudioSamples
    Global pGetSilenceValueForFormat.Proto_GetSilenceValueForFormat
    Global pGetAudioFormatName.Proto_GetAudioFormatName

    Global pOpenAudioDevice.Proto_OpenAudioDevice
    Global pCloseAudioDevice.Proto_CloseAudioDevice
    Global pIsAudioDevicePhysical.Proto_IsAudioDevicePhysical
    Global pIsAudioDevicePlayback.Proto_IsAudioDevicePlayback
    Global pCreateAudioStream.Proto_CreateAudioStream
    Global pBindAudioStream.Proto_BindAudioStream
    Global pBindAudioStreams.Proto_BindAudioStreams
    Global pUnbindAudioStream.Proto_UnbindAudioStream
    Global pUnbindAudioStreams.Proto_UnbindAudioStreams
    Global pGetAudioStreamFormat.Proto_GetAudioStreamFormat
    Global pSetAudioStreamFormat.Proto_SetAudioStreamFormat
    Global pGetAudioStreamFrequencyRatio.Proto_GetAudioStreamFrequencyRatio
    Global pSetAudioStreamFrequencyRatio.Proto_SetAudioStreamFrequencyRatio
    Global pGetAudioDeviceGain.Proto_GetAudioDeviceGain
    Global pSetAudioDeviceGain.Proto_SetAudioDeviceGain
    Global pGetAudioStreamGain.Proto_GetAudioStreamGain
    Global pSetAudioStreamGain.Proto_SetAudioStreamGain
    Global pMixAudio.Proto_MixAudio
    Global pGetAudioStreamProperties.Proto_GetAudioStreamProperties

    Global pGetAudioRecordingDevices.Proto_GetAudioRecordingDevices
    Global pGetAudioDeviceChannelMap.Proto_GetAudioDeviceChannelMap
    Global pGetAudioStreamInputChannelMap.Proto_GetAudioStreamInputChannelMap
    Global pSetAudioStreamInputChannelMap.Proto_SetAudioStreamInputChannelMap
    Global pGetAudioStreamOutputChannelMap.Proto_GetAudioStreamOutputChannelMap
    Global pSetAudioStreamOutputChannelMap.Proto_SetAudioStreamOutputChannelMap
    Global pLockAudioStream.Proto_LockAudioStream
    Global pUnlockAudioStream.Proto_UnlockAudioStream
    Global pClearAudioStream.Proto_ClearAudioStream
    Global pSetAudioStreamGetCallback.Proto_SetAudioStreamGetCallback
    Global pSetAudioStreamPutCallback.Proto_SetAudioStreamPutCallback
    Global pSetAudioPostmixCallback.Proto_SetAudioPostmixCallback

    Global pGetTicks.Proto_GetTicks
    Global pGetTicksNS.Proto_GetTicksNS
    Global pGetPerformanceCounter.Proto_GetPerformanceCounter
    Global pGetPerformanceFrequency.Proto_GetPerformanceFrequency
    Global pDelay.Proto_Delay
    Global pDelayNS.Proto_DelayNS
    Global pDelayPrecise.Proto_DelayPrecise
    Global pAddTimer.Proto_AddTimer
    Global pAddTimerNS.Proto_AddTimerNS
    Global pRemoveTimer.Proto_RemoveTimer

    Global pIOFromFile.Proto_IOFromFile
    Global pIOFromMem.Proto_IOFromMem
    Global pIOFromConstMem.Proto_IOFromConstMem
    Global pIOFromDynamicMem.Proto_IOFromDynamicMem
    Global pOpenIO.Proto_OpenIO
    Global pCloseIO.Proto_CloseIO
    Global pGetIOProperties.Proto_GetIOProperties
    Global pGetIOStatus.Proto_GetIOStatus
    Global pGetIOSize.Proto_GetIOSize
    Global pSeekIO.Proto_SeekIO
    Global pTellIO.Proto_TellIO
    Global pReadIO.Proto_ReadIO
    Global pWriteIO.Proto_WriteIO
    Global pFlushIO.Proto_FlushIO
    Global pLoadFile.Proto_LoadFile
    Global pLoadFile_IO.Proto_LoadFile_IO
    Global pSaveFile.Proto_SaveFile
    Global pSaveFile_IO.Proto_SaveFile_IO
    Global pReadU8.Proto_ReadU8
    Global pReadS8.Proto_ReadS8
    Global pReadU16LE.Proto_ReadU16LE
    Global pReadS16LE.Proto_ReadS16LE
    Global pReadU16BE.Proto_ReadU16BE
    Global pReadS16BE.Proto_ReadS16BE
    Global pReadU32LE.Proto_ReadU32LE
    Global pReadS32LE.Proto_ReadS32LE
    Global pReadU32BE.Proto_ReadU32BE
    Global pReadS32BE.Proto_ReadS32BE
    Global pReadU64LE.Proto_ReadU64LE
    Global pReadS64LE.Proto_ReadS64LE
    Global pReadU64BE.Proto_ReadU64BE
    Global pReadS64BE.Proto_ReadS64BE
    Global pWriteU8.Proto_WriteU8
    Global pWriteS8.Proto_WriteS8
    Global pWriteU16LE.Proto_WriteU16LE
    Global pWriteS16LE.Proto_WriteS16LE
    Global pWriteU16BE.Proto_WriteU16BE
    Global pWriteS16BE.Proto_WriteS16BE
    Global pWriteU32LE.Proto_WriteU32LE
    Global pWriteS32LE.Proto_WriteS32LE
    Global pWriteU32BE.Proto_WriteU32BE
    Global pWriteS32BE.Proto_WriteS32BE
    Global pWriteU64LE.Proto_WriteU64LE
    Global pWriteS64LE.Proto_WriteS64LE
    Global pWriteU64BE.Proto_WriteU64BE
    Global pWriteS64BE.Proto_WriteS64BE
    Global pLoadWAV_IO.Proto_LoadWAV_IO

    Global pCreateSurface.Proto_CreateSurface
    Global pCreateSurfaceFrom.Proto_CreateSurfaceFrom
    Global pDestroySurface.Proto_DestroySurface
    Global pDuplicateSurface.Proto_DuplicateSurface
    Global pLoadBMP.Proto_LoadBMP
    Global pLoadBMP_IO.Proto_LoadBMP_IO
    Global pSaveBMP.Proto_SaveBMP
    Global pSaveBMP_IO.Proto_SaveBMP_IO
    Global pLockSurface.Proto_LockSurface
    Global pUnlockSurface.Proto_UnlockSurface
    Global pReadSurfacePixel.Proto_ReadSurfacePixel
    Global pWriteSurfacePixel.Proto_WriteSurfacePixel
    Global pBlitSurface.Proto_BlitSurface
    Global pBlitSurfaceScaled.Proto_BlitSurfaceScaled
    Global pStretchSurface.Proto_StretchSurface
    Global pFillSurfaceRects.Proto_FillSurfaceRects
    Global pClearSurface.Proto_ClearSurface
    Global pFlipSurface.Proto_FlipSurface
    Global pConvertSurface.Proto_ConvertSurface
    Global pScaleSurface.Proto_ScaleSurface
    Global pSetSurfaceColorKey.Proto_SetSurfaceColorKey
    Global pGetSurfaceColorKey.Proto_GetSurfaceColorKey
    Global pSurfaceHasColorKey.Proto_SurfaceHasColorKey
    Global pSetSurfaceColorMod.Proto_SetSurfaceColorMod
    Global pGetSurfaceColorMod.Proto_GetSurfaceColorMod
    Global pSetSurfaceAlphaMod.Proto_SetSurfaceAlphaMod
    Global pGetSurfaceAlphaMod.Proto_GetSurfaceAlphaMod
    Global pSetSurfaceBlendMode.Proto_SetSurfaceBlendMode
    Global pGetSurfaceBlendMode.Proto_GetSurfaceBlendMode

    Global pGetBasePath.Proto_GetBasePath
    Global pGetPrefPath.Proto_GetPrefPath
    Global pGetCurrentDirectory.Proto_GetCurrentDirectory
    Global pGetPathInfo.Proto_GetPathInfo
    Global pEnumerateDirectory.Proto_EnumerateDirectory
    Global pGetPreferredLocales.Proto_GetPreferredLocales

    Global pGetNumGPUDrivers.Proto_GetNumGPUDrivers
    Global pGetGPUDriver.Proto_GetGPUDriver
    Global pCreateGPUDevice.Proto_CreateGPUDevice
    Global pCreateGPUDeviceWithProperties.Proto_CreateGPUDeviceWithProperties
    Global pDestroyGPUDevice.Proto_DestroyGPUDevice
    Global pGetGPUDeviceDriver.Proto_GetGPUDeviceDriver
    Global pGetGPUDeviceProperties.Proto_GetGPUDeviceProperties
    Global pGetGPUShaderFormats.Proto_GetGPUShaderFormats
    Global pClaimWindowForGPUDevice.Proto_ClaimWindowForGPUDevice
    Global pReleaseWindowFromGPUDevice.Proto_ReleaseWindowFromGPUDevice
    Global pWindowSupportsGPUPresentMode.Proto_WindowSupportsGPUPresentMode
    Global pWindowSupportsGPUSwapchainComposition.Proto_WindowSupportsGPUSwapchainComposition
    Global pGetGPUSwapchainTextureFormat.Proto_GetGPUSwapchainTextureFormat
    Global pSetGPUSwapchainParameters.Proto_SetGPUSwapchainParameters
    Global pSetGPUAllowedFramesInFlight.Proto_SetGPUAllowedFramesInFlight
    Global pWaitForGPUSwapchain.Proto_WaitForGPUSwapchain
    Global pAcquireGPUCommandBuffer.Proto_AcquireGPUCommandBuffer
    Global pAcquireGPUSwapchainTexture.Proto_AcquireGPUSwapchainTexture
    Global pWaitAndAcquireGPUSwapchainTexture.Proto_WaitAndAcquireGPUSwapchainTexture
    Global pSubmitGPUCommandBuffer.Proto_SubmitGPUCommandBuffer
    Global pSubmitGPUCommandBufferAndAcquireFence.Proto_SubmitGPUCommandBufferAndAcquireFence
    Global pCancelGPUCommandBuffer.Proto_CancelGPUCommandBuffer
    Global pBeginGPURenderPass.Proto_BeginGPURenderPass
    Global pEndGPURenderPass.Proto_EndGPURenderPass
    Global pSetGPUViewport.Proto_SetGPUViewport
    Global pSetGPUScissor.Proto_SetGPUScissor
    Global pWaitForGPUFences.Proto_WaitForGPUFences
    Global pQueryGPUFence.Proto_QueryGPUFence
    Global pReleaseGPUFence.Proto_ReleaseGPUFence
    Global pWaitForGPUIdle.Proto_WaitForGPUIdle
    Global pGetGPUTextureFormatFromPixelFormat.Proto_GetGPUTextureFormatFromPixelFormat
    Global pGetPixelFormatFromGPUTextureFormat.Proto_GetPixelFormatFromGPUTextureFormat

    Global pCreateGPUShader.Proto_CreateGPUShader
    Global pReleaseGPUShader.Proto_ReleaseGPUShader
    Global pCreateGPUGraphicsPipeline.Proto_CreateGPUGraphicsPipeline
    Global pReleaseGPUGraphicsPipeline.Proto_ReleaseGPUGraphicsPipeline
    Global pCreateGPUBuffer.Proto_CreateGPUBuffer
    Global pReleaseGPUBuffer.Proto_ReleaseGPUBuffer
    Global pSetGPUBufferName.Proto_SetGPUBufferName
    Global pCreateGPUTransferBuffer.Proto_CreateGPUTransferBuffer
    Global pReleaseGPUTransferBuffer.Proto_ReleaseGPUTransferBuffer
    Global pMapGPUTransferBuffer.Proto_MapGPUTransferBuffer
    Global pUnmapGPUTransferBuffer.Proto_UnmapGPUTransferBuffer
    Global pBeginGPUCopyPass.Proto_BeginGPUCopyPass
    Global pEndGPUCopyPass.Proto_EndGPUCopyPass
    Global pUploadToGPUBuffer.Proto_UploadToGPUBuffer
    Global pBindGPUGraphicsPipeline.Proto_BindGPUGraphicsPipeline
    Global pBindGPUVertexBuffers.Proto_BindGPUVertexBuffers
    Global pDrawGPUPrimitives.Proto_DrawGPUPrimitives

    Global pCreateGPUTexture.Proto_CreateGPUTexture
    Global pReleaseGPUTexture.Proto_ReleaseGPUTexture
    Global pSetGPUTextureName.Proto_SetGPUTextureName
    Global pCalculateGPUTextureFormatSize.Proto_CalculateGPUTextureFormatSize
    Global pCreateGPUSampler.Proto_CreateGPUSampler
    Global pReleaseGPUSampler.Proto_ReleaseGPUSampler
    Global pUploadToGPUTexture.Proto_UploadToGPUTexture
    Global pDownloadFromGPUTexture.Proto_DownloadFromGPUTexture
    Global pBlitGPUTexture.Proto_BlitGPUTexture
    Global pGenerateMipmapsForGPUTexture.Proto_GenerateMipmapsForGPUTexture
    Global pBindGPUVertexSamplers.Proto_BindGPUVertexSamplers
    Global pBindGPUFragmentSamplers.Proto_BindGPUFragmentSamplers
    Global pBindGPUVertexStorageBuffers.Proto_BindGPUVertexStorageBuffers
    Global pBindGPUFragmentStorageBuffers.Proto_BindGPUFragmentStorageBuffers
    Global pBindGPUVertexStorageTextures.Proto_BindGPUVertexStorageTextures
    Global pBindGPUFragmentStorageTextures.Proto_BindGPUFragmentStorageTextures
    Global pBindGPUIndexBuffer.Proto_BindGPUIndexBuffer
    Global pDrawGPUIndexedPrimitives.Proto_DrawGPUIndexedPrimitives

    Global pPushGPUVertexUniformData.Proto_PushGPUVertexUniformData
    Global pPushGPUFragmentUniformData.Proto_PushGPUFragmentUniformData
    Global pPushGPUComputeUniformData.Proto_PushGPUComputeUniformData
    Global pCreateGPUComputePipeline.Proto_CreateGPUComputePipeline
    Global pReleaseGPUComputePipeline.Proto_ReleaseGPUComputePipeline
    Global pBeginGPUComputePass.Proto_BeginGPUComputePass
    Global pEndGPUComputePass.Proto_EndGPUComputePass
    Global pBindGPUComputePipeline.Proto_BindGPUComputePipeline
    Global pDispatchGPUCompute.Proto_DispatchGPUCompute
    Global pDispatchGPUComputeIndirect.Proto_DispatchGPUComputeIndirect
    Global pBindGPUComputeStorageBuffers.Proto_BindGPUComputeStorageBuffers
    Global pBindGPUComputeStorageTextures.Proto_BindGPUComputeStorageTextures

    Global pGPUSupportsShaderFormats.Proto_GPUSupportsShaderFormats
    Global pGPUSupportsProperties.Proto_GPUSupportsProperties
    Global pGPUTextureSupportsFormat.Proto_GPUTextureSupportsFormat
    Global pGPUTextureSupportsSampleCount.Proto_GPUTextureSupportsSampleCount
    Global pGPUTextureFormatTexelBlockSize.Proto_GPUTextureFormatTexelBlockSize
    Global pSetGPUStencilReference.Proto_SetGPUStencilReference
    Global pSetGPUBlendConstants.Proto_SetGPUBlendConstants

    Global pDownloadFromGPUBuffer.Proto_DownloadFromGPUBuffer
    Global pCopyGPUBufferToBuffer.Proto_CopyGPUBufferToBuffer
    Global pCopyGPUTextureToTexture.Proto_CopyGPUTextureToTexture
    Global pDrawGPUPrimitivesIndirect.Proto_DrawGPUPrimitivesIndirect
    Global pDrawGPUIndexedPrimitivesIndirect.Proto_DrawGPUIndexedPrimitivesIndirect
    Global pBindGPUComputeSamplers.Proto_BindGPUComputeSamplers
    Global pPushGPUDebugGroup.Proto_PushGPUDebugGroup
    Global pPopGPUDebugGroup.Proto_PopGPUDebugGroup
    Global pInsertGPUDebugLabel.Proto_InsertGPUDebugLabel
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

        pGetNumVideoDrivers                = GetFunction(Library, "SDL_GetNumVideoDrivers")
        pGetVideoDriver                    = GetFunction(Library, "SDL_GetVideoDriver")
        pGetCurrentVideoDriver             = GetFunction(Library, "SDL_GetCurrentVideoDriver")
        pGetDisplays                       = GetFunction(Library, "SDL_GetDisplays")
        pGetPrimaryDisplay                 = GetFunction(Library, "SDL_GetPrimaryDisplay")
        pGetDisplayName                    = GetFunction(Library, "SDL_GetDisplayName")
        pGetDisplayBounds                  = GetFunction(Library, "SDL_GetDisplayBounds")
        pGetDisplayUsableBounds            = GetFunction(Library, "SDL_GetDisplayUsableBounds")
        pGetCurrentDisplayMode             = GetFunction(Library, "SDL_GetCurrentDisplayMode")
        pGetDesktopDisplayMode             = GetFunction(Library, "SDL_GetDesktopDisplayMode")
        pGetDisplayForWindow               = GetFunction(Library, "SDL_GetDisplayForWindow")
        pCreateWindow                      = GetFunction(Library, "SDL_CreateWindow")
        pDestroyWindow                     = GetFunction(Library, "SDL_DestroyWindow")
        pGetWindows                        = GetFunction(Library, "SDL_GetWindows")
        pGetWindowID                       = GetFunction(Library, "SDL_GetWindowID")
        pGetWindowFromID                   = GetFunction(Library, "SDL_GetWindowFromID")
        pGetWindowTitle                    = GetFunction(Library, "SDL_GetWindowTitle")
        pSetWindowTitle                    = GetFunction(Library, "SDL_SetWindowTitle")
        pGetWindowSize                     = GetFunction(Library, "SDL_GetWindowSize")
        pSetWindowSize                     = GetFunction(Library, "SDL_SetWindowSize")
        pGetWindowSizeInPixels             = GetFunction(Library, "SDL_GetWindowSizeInPixels")
        pGetWindowPosition                 = GetFunction(Library, "SDL_GetWindowPosition")
        pSetWindowPosition                 = GetFunction(Library, "SDL_SetWindowPosition")
        pGetWindowFlags                    = GetFunction(Library, "SDL_GetWindowFlags")
        pGetWindowDisplayScale             = GetFunction(Library, "SDL_GetWindowDisplayScale")
        pShowWindow                        = GetFunction(Library, "SDL_ShowWindow")
        pHideWindow                        = GetFunction(Library, "SDL_HideWindow")
        pRaiseWindow                       = GetFunction(Library, "SDL_RaiseWindow")
        pMaximizeWindow                    = GetFunction(Library, "SDL_MaximizeWindow")
        pMinimizeWindow                    = GetFunction(Library, "SDL_MinimizeWindow")
        pRestoreWindow                     = GetFunction(Library, "SDL_RestoreWindow")
        pSetWindowResizable                = GetFunction(Library, "SDL_SetWindowResizable")
        pSetWindowFullscreen               = GetFunction(Library, "SDL_SetWindowFullscreen")
        pSetWindowBordered                 = GetFunction(Library, "SDL_SetWindowBordered")
        pGetWindowSurface                  = GetFunction(Library, "SDL_GetWindowSurface")
        pUpdateWindowSurface               = GetFunction(Library, "SDL_UpdateWindowSurface")
        pDestroyWindowSurface              = GetFunction(Library, "SDL_DestroyWindowSurface")
        pFillSurfaceRect                   = GetFunction(Library, "SDL_FillSurfaceRect")
        pMapSurfaceRGB                     = GetFunction(Library, "SDL_MapSurfaceRGB")
        pMapSurfaceRGBA                    = GetFunction(Library, "SDL_MapSurfaceRGBA")

        pGetNumRenderDrivers               = GetFunction(Library, "SDL_GetNumRenderDrivers")
        pGetRenderDriver                   = GetFunction(Library, "SDL_GetRenderDriver")
        pCreateRenderer                    = GetFunction(Library, "SDL_CreateRenderer")
        pCreateWindowAndRenderer           = GetFunction(Library, "SDL_CreateWindowAndRenderer")
        pCreateSoftwareRenderer            = GetFunction(Library, "SDL_CreateSoftwareRenderer")
        pDestroyRenderer                   = GetFunction(Library, "SDL_DestroyRenderer")
        pGetRenderer                       = GetFunction(Library, "SDL_GetRenderer")
        pGetRenderWindow                   = GetFunction(Library, "SDL_GetRenderWindow")
        pGetRendererName                   = GetFunction(Library, "SDL_GetRendererName")
        pGetRendererProperties             = GetFunction(Library, "SDL_GetRendererProperties")
        pFlushRenderer                     = GetFunction(Library, "SDL_FlushRenderer")
        pSetRenderDrawColor                = GetFunction(Library, "SDL_SetRenderDrawColor")
        pGetRenderDrawColor                = GetFunction(Library, "SDL_GetRenderDrawColor")
        pSetRenderDrawBlendMode            = GetFunction(Library, "SDL_SetRenderDrawBlendMode")
        pGetRenderDrawBlendMode            = GetFunction(Library, "SDL_GetRenderDrawBlendMode")
        pSetRenderVSync                    = GetFunction(Library, "SDL_SetRenderVSync")
        pGetRenderVSync                    = GetFunction(Library, "SDL_GetRenderVSync")
        pRenderClear                       = GetFunction(Library, "SDL_RenderClear")
        pRenderPresent                     = GetFunction(Library, "SDL_RenderPresent")
        pRenderPoint                       = GetFunction(Library, "SDL_RenderPoint")
        pRenderPoints                      = GetFunction(Library, "SDL_RenderPoints")
        pRenderLine                        = GetFunction(Library, "SDL_RenderLine")
        pRenderLines                       = GetFunction(Library, "SDL_RenderLines")
        pRenderRect                        = GetFunction(Library, "SDL_RenderRect")
        pRenderRects                       = GetFunction(Library, "SDL_RenderRects")
        pRenderFillRect                    = GetFunction(Library, "SDL_RenderFillRect")
        pRenderFillRects                   = GetFunction(Library, "SDL_RenderFillRects")
        pRenderDebugText                   = GetFunction(Library, "SDL_RenderDebugText")
        pSetRenderViewport                 = GetFunction(Library, "SDL_SetRenderViewport")
        pGetRenderViewport                 = GetFunction(Library, "SDL_GetRenderViewport")
        pRenderViewportSet                 = GetFunction(Library, "SDL_RenderViewportSet")
        pSetRenderClipRect                 = GetFunction(Library, "SDL_SetRenderClipRect")
        pGetRenderClipRect                 = GetFunction(Library, "SDL_GetRenderClipRect")
        pRenderClipEnabled                 = GetFunction(Library, "SDL_RenderClipEnabled")
        pSetRenderScale                    = GetFunction(Library, "SDL_SetRenderScale")
        pGetRenderScale                    = GetFunction(Library, "SDL_GetRenderScale")
        pSetRenderLogicalPresentation      = GetFunction(Library, "SDL_SetRenderLogicalPresentation")
        pGetRenderLogicalPresentation      = GetFunction(Library, "SDL_GetRenderLogicalPresentation")
        pGetRenderOutputSize               = GetFunction(Library, "SDL_GetRenderOutputSize")
        pGetCurrentRenderOutputSize        = GetFunction(Library, "SDL_GetCurrentRenderOutputSize")
        pRenderCoordinatesFromWindow       = GetFunction(Library, "SDL_RenderCoordinatesFromWindow")
        pRenderCoordinatesToWindow         = GetFunction(Library, "SDL_RenderCoordinatesToWindow")
        pConvertEventToRenderCoordinates   = GetFunction(Library, "SDL_ConvertEventToRenderCoordinates")
        pSetRenderTarget                   = GetFunction(Library, "SDL_SetRenderTarget")
        pGetRenderTarget                   = GetFunction(Library, "SDL_GetRenderTarget")
        pRenderReadPixels                  = GetFunction(Library, "SDL_RenderReadPixels")
        pCreateTexture                     = GetFunction(Library, "SDL_CreateTexture")
        pCreateTextureFromSurface          = GetFunction(Library, "SDL_CreateTextureFromSurface")
        pDestroyTexture                    = GetFunction(Library, "SDL_DestroyTexture")
        pGetTextureSize                    = GetFunction(Library, "SDL_GetTextureSize")
        pGetTextureProperties              = GetFunction(Library, "SDL_GetTextureProperties")
        pGetRendererFromTexture            = GetFunction(Library, "SDL_GetRendererFromTexture")
        pSetTextureBlendMode               = GetFunction(Library, "SDL_SetTextureBlendMode")
        pGetTextureBlendMode               = GetFunction(Library, "SDL_GetTextureBlendMode")
        pSetTextureAlphaMod                = GetFunction(Library, "SDL_SetTextureAlphaMod")
        pGetTextureAlphaMod                = GetFunction(Library, "SDL_GetTextureAlphaMod")
        pSetTextureColorMod                = GetFunction(Library, "SDL_SetTextureColorMod")
        pGetTextureColorMod                = GetFunction(Library, "SDL_GetTextureColorMod")
        pSetTextureScaleMode               = GetFunction(Library, "SDL_SetTextureScaleMode")
        pGetTextureScaleMode               = GetFunction(Library, "SDL_GetTextureScaleMode")
        pSetRenderTextureAddressMode       = GetFunction(Library, "SDL_SetRenderTextureAddressMode")
        pGetRenderTextureAddressMode       = GetFunction(Library, "SDL_GetRenderTextureAddressMode")
        pUpdateTexture                     = GetFunction(Library, "SDL_UpdateTexture")
        pLockTexture                       = GetFunction(Library, "SDL_LockTexture")
        pLockTextureToSurface              = GetFunction(Library, "SDL_LockTextureToSurface")
        pUnlockTexture                     = GetFunction(Library, "SDL_UnlockTexture")
        pRenderTexture                     = GetFunction(Library, "SDL_RenderTexture")
        pRenderTextureRotated              = GetFunction(Library, "SDL_RenderTextureRotated")
        pRenderTextureTiled                = GetFunction(Library, "SDL_RenderTextureTiled")
        pRenderTextureAffine               = GetFunction(Library, "SDL_RenderTextureAffine")

        pGetNumAudioDrivers                     = GetFunction(Library, "SDL_GetNumAudioDrivers")
        pGetAudioDriver                         = GetFunction(Library, "SDL_GetAudioDriver")
        pGetCurrentAudioDriver                  = GetFunction(Library, "SDL_GetCurrentAudioDriver")
        pGetAudioPlaybackDevices                = GetFunction(Library, "SDL_GetAudioPlaybackDevices")
        pGetAudioDeviceName                     = GetFunction(Library, "SDL_GetAudioDeviceName")
        pOpenAudioDeviceStream                  = GetFunction(Library, "SDL_OpenAudioDeviceStream")
        pDestroyAudioStream                     = GetFunction(Library, "SDL_DestroyAudioStream")
        pGetAudioStreamDevice                   = GetFunction(Library, "SDL_GetAudioStreamDevice")
        pPutAudioStreamData                     = GetFunction(Library, "SDL_PutAudioStreamData")
        pGetAudioStreamQueued                   = GetFunction(Library, "SDL_GetAudioStreamQueued")
        pFlushAudioStream                       = GetFunction(Library, "SDL_FlushAudioStream")
        pPauseAudioStreamDevice                 = GetFunction(Library, "SDL_PauseAudioStreamDevice")
        pResumeAudioStreamDevice                = GetFunction(Library, "SDL_ResumeAudioStreamDevice")
        pAudioStreamDevicePaused                = GetFunction(Library, "SDL_AudioStreamDevicePaused")
        pLoadWAV                                = GetFunction(Library, "SDL_LoadWAV")
        pConvertAudioSamples                    = GetFunction(Library, "SDL_ConvertAudioSamples")
        pGetSilenceValueForFormat               = GetFunction(Library, "SDL_GetSilenceValueForFormat")
        pGetAudioFormatName                     = GetFunction(Library, "SDL_GetAudioFormatName")

        pOpenAudioDevice                        = GetFunction(Library, "SDL_OpenAudioDevice")
        pCloseAudioDevice                       = GetFunction(Library, "SDL_CloseAudioDevice")
        pIsAudioDevicePhysical                  = GetFunction(Library, "SDL_IsAudioDevicePhysical")
        pIsAudioDevicePlayback                  = GetFunction(Library, "SDL_IsAudioDevicePlayback")
        pCreateAudioStream                      = GetFunction(Library, "SDL_CreateAudioStream")
        pBindAudioStream                        = GetFunction(Library, "SDL_BindAudioStream")
        pBindAudioStreams                       = GetFunction(Library, "SDL_BindAudioStreams")
        pUnbindAudioStream                      = GetFunction(Library, "SDL_UnbindAudioStream")
        pUnbindAudioStreams                     = GetFunction(Library, "SDL_UnbindAudioStreams")
        pGetAudioStreamFormat                   = GetFunction(Library, "SDL_GetAudioStreamFormat")
        pSetAudioStreamFormat                   = GetFunction(Library, "SDL_SetAudioStreamFormat")
        pGetAudioStreamFrequencyRatio           = GetFunction(Library, "SDL_GetAudioStreamFrequencyRatio")
        pSetAudioStreamFrequencyRatio           = GetFunction(Library, "SDL_SetAudioStreamFrequencyRatio")
        pGetAudioDeviceGain                     = GetFunction(Library, "SDL_GetAudioDeviceGain")
        pSetAudioDeviceGain                     = GetFunction(Library, "SDL_SetAudioDeviceGain")
        pGetAudioStreamGain                     = GetFunction(Library, "SDL_GetAudioStreamGain")
        pSetAudioStreamGain                     = GetFunction(Library, "SDL_SetAudioStreamGain")
        pMixAudio                               = GetFunction(Library, "SDL_MixAudio")
        pGetAudioStreamProperties               = GetFunction(Library, "SDL_GetAudioStreamProperties")

        pGetAudioRecordingDevices               = GetFunction(Library, "SDL_GetAudioRecordingDevices")
        pGetAudioDeviceChannelMap               = GetFunction(Library, "SDL_GetAudioDeviceChannelMap")
        pGetAudioStreamInputChannelMap          = GetFunction(Library, "SDL_GetAudioStreamInputChannelMap")
        pSetAudioStreamInputChannelMap          = GetFunction(Library, "SDL_SetAudioStreamInputChannelMap")
        pGetAudioStreamOutputChannelMap         = GetFunction(Library, "SDL_GetAudioStreamOutputChannelMap")
        pSetAudioStreamOutputChannelMap         = GetFunction(Library, "SDL_SetAudioStreamOutputChannelMap")
        pLockAudioStream                        = GetFunction(Library, "SDL_LockAudioStream")
        pUnlockAudioStream                      = GetFunction(Library, "SDL_UnlockAudioStream")
        pClearAudioStream                       = GetFunction(Library, "SDL_ClearAudioStream")
        pSetAudioStreamGetCallback              = GetFunction(Library, "SDL_SetAudioStreamGetCallback")
        pSetAudioStreamPutCallback              = GetFunction(Library, "SDL_SetAudioStreamPutCallback")
        pSetAudioPostmixCallback                = GetFunction(Library, "SDL_SetAudioPostmixCallback")

        pGetTicks                               = GetFunction(Library, "SDL_GetTicks")
        pGetTicksNS                             = GetFunction(Library, "SDL_GetTicksNS")
        pGetPerformanceCounter                  = GetFunction(Library, "SDL_GetPerformanceCounter")
        pGetPerformanceFrequency                = GetFunction(Library, "SDL_GetPerformanceFrequency")
        pDelay                                  = GetFunction(Library, "SDL_Delay")
        pDelayNS                                = GetFunction(Library, "SDL_DelayNS")
        pDelayPrecise                           = GetFunction(Library, "SDL_DelayPrecise")
        pAddTimer                               = GetFunction(Library, "SDL_AddTimer")
        pAddTimerNS                             = GetFunction(Library, "SDL_AddTimerNS")
        pRemoveTimer                            = GetFunction(Library, "SDL_RemoveTimer")

        pIOFromFile                             = GetFunction(Library, "SDL_IOFromFile")
        pIOFromMem                              = GetFunction(Library, "SDL_IOFromMem")
        pIOFromConstMem                         = GetFunction(Library, "SDL_IOFromConstMem")
        pIOFromDynamicMem                       = GetFunction(Library, "SDL_IOFromDynamicMem")
        pOpenIO                                 = GetFunction(Library, "SDL_OpenIO")
        pCloseIO                                = GetFunction(Library, "SDL_CloseIO")
        pGetIOProperties                        = GetFunction(Library, "SDL_GetIOProperties")
        pGetIOStatus                            = GetFunction(Library, "SDL_GetIOStatus")
        pGetIOSize                              = GetFunction(Library, "SDL_GetIOSize")
        pSeekIO                                 = GetFunction(Library, "SDL_SeekIO")
        pTellIO                                 = GetFunction(Library, "SDL_TellIO")
        pReadIO                                 = GetFunction(Library, "SDL_ReadIO")
        pWriteIO                                = GetFunction(Library, "SDL_WriteIO")
        pFlushIO                                = GetFunction(Library, "SDL_FlushIO")
        pLoadFile                               = GetFunction(Library, "SDL_LoadFile")
        pLoadFile_IO                            = GetFunction(Library, "SDL_LoadFile_IO")
        pSaveFile                               = GetFunction(Library, "SDL_SaveFile")
        pSaveFile_IO                            = GetFunction(Library, "SDL_SaveFile_IO")
        pReadU8                                 = GetFunction(Library, "SDL_ReadU8")
        pReadS8                                 = GetFunction(Library, "SDL_ReadS8")
        pReadU16LE                              = GetFunction(Library, "SDL_ReadU16LE")
        pReadS16LE                              = GetFunction(Library, "SDL_ReadS16LE")
        pReadU16BE                              = GetFunction(Library, "SDL_ReadU16BE")
        pReadS16BE                              = GetFunction(Library, "SDL_ReadS16BE")
        pReadU32LE                              = GetFunction(Library, "SDL_ReadU32LE")
        pReadS32LE                              = GetFunction(Library, "SDL_ReadS32LE")
        pReadU32BE                              = GetFunction(Library, "SDL_ReadU32BE")
        pReadS32BE                              = GetFunction(Library, "SDL_ReadS32BE")
        pReadU64LE                              = GetFunction(Library, "SDL_ReadU64LE")
        pReadS64LE                              = GetFunction(Library, "SDL_ReadS64LE")
        pReadU64BE                              = GetFunction(Library, "SDL_ReadU64BE")
        pReadS64BE                              = GetFunction(Library, "SDL_ReadS64BE")
        pWriteU8                                = GetFunction(Library, "SDL_WriteU8")
        pWriteS8                                = GetFunction(Library, "SDL_WriteS8")
        pWriteU16LE                             = GetFunction(Library, "SDL_WriteU16LE")
        pWriteS16LE                             = GetFunction(Library, "SDL_WriteS16LE")
        pWriteU16BE                             = GetFunction(Library, "SDL_WriteU16BE")
        pWriteS16BE                             = GetFunction(Library, "SDL_WriteS16BE")
        pWriteU32LE                             = GetFunction(Library, "SDL_WriteU32LE")
        pWriteS32LE                             = GetFunction(Library, "SDL_WriteS32LE")
        pWriteU32BE                             = GetFunction(Library, "SDL_WriteU32BE")
        pWriteS32BE                             = GetFunction(Library, "SDL_WriteS32BE")
        pWriteU64LE                             = GetFunction(Library, "SDL_WriteU64LE")
        pWriteS64LE                             = GetFunction(Library, "SDL_WriteS64LE")
        pWriteU64BE                             = GetFunction(Library, "SDL_WriteU64BE")
        pWriteS64BE                             = GetFunction(Library, "SDL_WriteS64BE")
        pLoadWAV_IO                             = GetFunction(Library, "SDL_LoadWAV_IO")

        pCreateSurface                          = GetFunction(Library, "SDL_CreateSurface")
        pCreateSurfaceFrom                      = GetFunction(Library, "SDL_CreateSurfaceFrom")
        pDestroySurface                         = GetFunction(Library, "SDL_DestroySurface")
        pDuplicateSurface                       = GetFunction(Library, "SDL_DuplicateSurface")
        pLoadBMP                                = GetFunction(Library, "SDL_LoadBMP")
        pLoadBMP_IO                             = GetFunction(Library, "SDL_LoadBMP_IO")
        pSaveBMP                                = GetFunction(Library, "SDL_SaveBMP")
        pSaveBMP_IO                             = GetFunction(Library, "SDL_SaveBMP_IO")
        pLockSurface                            = GetFunction(Library, "SDL_LockSurface")
        pUnlockSurface                          = GetFunction(Library, "SDL_UnlockSurface")
        pReadSurfacePixel                       = GetFunction(Library, "SDL_ReadSurfacePixel")
        pWriteSurfacePixel                      = GetFunction(Library, "SDL_WriteSurfacePixel")
        pBlitSurface                            = GetFunction(Library, "SDL_BlitSurface")
        pBlitSurfaceScaled                      = GetFunction(Library, "SDL_BlitSurfaceScaled")
        pStretchSurface                         = GetFunction(Library, "SDL_StretchSurface")
        pFillSurfaceRects                       = GetFunction(Library, "SDL_FillSurfaceRects")
        pClearSurface                           = GetFunction(Library, "SDL_ClearSurface")
        pFlipSurface                            = GetFunction(Library, "SDL_FlipSurface")
        pConvertSurface                         = GetFunction(Library, "SDL_ConvertSurface")
        pScaleSurface                           = GetFunction(Library, "SDL_ScaleSurface")
        pSetSurfaceColorKey                     = GetFunction(Library, "SDL_SetSurfaceColorKey")
        pGetSurfaceColorKey                     = GetFunction(Library, "SDL_GetSurfaceColorKey")
        pSurfaceHasColorKey                     = GetFunction(Library, "SDL_SurfaceHasColorKey")
        pSetSurfaceColorMod                     = GetFunction(Library, "SDL_SetSurfaceColorMod")
        pGetSurfaceColorMod                     = GetFunction(Library, "SDL_GetSurfaceColorMod")
        pSetSurfaceAlphaMod                     = GetFunction(Library, "SDL_SetSurfaceAlphaMod")
        pGetSurfaceAlphaMod                     = GetFunction(Library, "SDL_GetSurfaceAlphaMod")
        pSetSurfaceBlendMode                    = GetFunction(Library, "SDL_SetSurfaceBlendMode")
        pGetSurfaceBlendMode                    = GetFunction(Library, "SDL_GetSurfaceBlendMode")

        pGetBasePath                            = GetFunction(Library, "SDL_GetBasePath")
        pGetPrefPath                            = GetFunction(Library, "SDL_GetPrefPath")
        pGetCurrentDirectory                    = GetFunction(Library, "SDL_GetCurrentDirectory")
        pGetPathInfo                            = GetFunction(Library, "SDL_GetPathInfo")
        pEnumerateDirectory                     = GetFunction(Library, "SDL_EnumerateDirectory")
        pGetPreferredLocales                    = GetFunction(Library, "SDL_GetPreferredLocales")

        pGetNumGPUDrivers                       = GetFunction(Library, "SDL_GetNumGPUDrivers")
        pGetGPUDriver                           = GetFunction(Library, "SDL_GetGPUDriver")
        pCreateGPUDevice                        = GetFunction(Library, "SDL_CreateGPUDevice")
        pCreateGPUDeviceWithProperties          = GetFunction(Library, "SDL_CreateGPUDeviceWithProperties")
        pDestroyGPUDevice                       = GetFunction(Library, "SDL_DestroyGPUDevice")
        pGetGPUDeviceDriver                     = GetFunction(Library, "SDL_GetGPUDeviceDriver")
        pGetGPUDeviceProperties                 = GetFunction(Library, "SDL_GetGPUDeviceProperties")
        pGetGPUShaderFormats                    = GetFunction(Library, "SDL_GetGPUShaderFormats")
        pClaimWindowForGPUDevice                = GetFunction(Library, "SDL_ClaimWindowForGPUDevice")
        pReleaseWindowFromGPUDevice             = GetFunction(Library, "SDL_ReleaseWindowFromGPUDevice")
        pWindowSupportsGPUPresentMode           = GetFunction(Library, "SDL_WindowSupportsGPUPresentMode")
        pWindowSupportsGPUSwapchainComposition  = GetFunction(Library, "SDL_WindowSupportsGPUSwapchainComposition")
        pGetGPUSwapchainTextureFormat           = GetFunction(Library, "SDL_GetGPUSwapchainTextureFormat")
        pSetGPUSwapchainParameters              = GetFunction(Library, "SDL_SetGPUSwapchainParameters")
        pSetGPUAllowedFramesInFlight            = GetFunction(Library, "SDL_SetGPUAllowedFramesInFlight")
        pWaitForGPUSwapchain                    = GetFunction(Library, "SDL_WaitForGPUSwapchain")
        pAcquireGPUCommandBuffer                = GetFunction(Library, "SDL_AcquireGPUCommandBuffer")
        pAcquireGPUSwapchainTexture             = GetFunction(Library, "SDL_AcquireGPUSwapchainTexture")
        pWaitAndAcquireGPUSwapchainTexture      = GetFunction(Library, "SDL_WaitAndAcquireGPUSwapchainTexture")
        pSubmitGPUCommandBuffer                 = GetFunction(Library, "SDL_SubmitGPUCommandBuffer")
        pSubmitGPUCommandBufferAndAcquireFence  = GetFunction(Library, "SDL_SubmitGPUCommandBufferAndAcquireFence")
        pCancelGPUCommandBuffer                 = GetFunction(Library, "SDL_CancelGPUCommandBuffer")
        pBeginGPURenderPass                     = GetFunction(Library, "SDL_BeginGPURenderPass")
        pEndGPURenderPass                       = GetFunction(Library, "SDL_EndGPURenderPass")
        pSetGPUViewport                         = GetFunction(Library, "SDL_SetGPUViewport")
        pSetGPUScissor                          = GetFunction(Library, "SDL_SetGPUScissor")
        pWaitForGPUFences                       = GetFunction(Library, "SDL_WaitForGPUFences")
        pQueryGPUFence                          = GetFunction(Library, "SDL_QueryGPUFence")
        pReleaseGPUFence                        = GetFunction(Library, "SDL_ReleaseGPUFence")
        pWaitForGPUIdle                         = GetFunction(Library, "SDL_WaitForGPUIdle")
        pGetGPUTextureFormatFromPixelFormat     = GetFunction(Library, "SDL_GetGPUTextureFormatFromPixelFormat")
        pGetPixelFormatFromGPUTextureFormat     = GetFunction(Library, "SDL_GetPixelFormatFromGPUTextureFormat")

        pCreateGPUShader                        = GetFunction(Library, "SDL_CreateGPUShader")
        pReleaseGPUShader                       = GetFunction(Library, "SDL_ReleaseGPUShader")
        pCreateGPUGraphicsPipeline              = GetFunction(Library, "SDL_CreateGPUGraphicsPipeline")
        pReleaseGPUGraphicsPipeline             = GetFunction(Library, "SDL_ReleaseGPUGraphicsPipeline")
        pCreateGPUBuffer                        = GetFunction(Library, "SDL_CreateGPUBuffer")
        pReleaseGPUBuffer                       = GetFunction(Library, "SDL_ReleaseGPUBuffer")
        pSetGPUBufferName                       = GetFunction(Library, "SDL_SetGPUBufferName")
        pCreateGPUTransferBuffer                = GetFunction(Library, "SDL_CreateGPUTransferBuffer")
        pReleaseGPUTransferBuffer               = GetFunction(Library, "SDL_ReleaseGPUTransferBuffer")
        pMapGPUTransferBuffer                   = GetFunction(Library, "SDL_MapGPUTransferBuffer")
        pUnmapGPUTransferBuffer                 = GetFunction(Library, "SDL_UnmapGPUTransferBuffer")
        pBeginGPUCopyPass                       = GetFunction(Library, "SDL_BeginGPUCopyPass")
        pEndGPUCopyPass                         = GetFunction(Library, "SDL_EndGPUCopyPass")
        pUploadToGPUBuffer                      = GetFunction(Library, "SDL_UploadToGPUBuffer")
        pBindGPUGraphicsPipeline                = GetFunction(Library, "SDL_BindGPUGraphicsPipeline")
        pBindGPUVertexBuffers                   = GetFunction(Library, "SDL_BindGPUVertexBuffers")
        pDrawGPUPrimitives                      = GetFunction(Library, "SDL_DrawGPUPrimitives")

        pCreateGPUTexture                       = GetFunction(Library, "SDL_CreateGPUTexture")
        pReleaseGPUTexture                      = GetFunction(Library, "SDL_ReleaseGPUTexture")
        pSetGPUTextureName                      = GetFunction(Library, "SDL_SetGPUTextureName")
        pCalculateGPUTextureFormatSize          = GetFunction(Library, "SDL_CalculateGPUTextureFormatSize")
        pCreateGPUSampler                       = GetFunction(Library, "SDL_CreateGPUSampler")
        pReleaseGPUSampler                      = GetFunction(Library, "SDL_ReleaseGPUSampler")
        pUploadToGPUTexture                     = GetFunction(Library, "SDL_UploadToGPUTexture")
        pDownloadFromGPUTexture                 = GetFunction(Library, "SDL_DownloadFromGPUTexture")
        pBlitGPUTexture                         = GetFunction(Library, "SDL_BlitGPUTexture")
        pGenerateMipmapsForGPUTexture           = GetFunction(Library, "SDL_GenerateMipmapsForGPUTexture")
        pBindGPUVertexSamplers                  = GetFunction(Library, "SDL_BindGPUVertexSamplers")
        pBindGPUFragmentSamplers                = GetFunction(Library, "SDL_BindGPUFragmentSamplers")
        pBindGPUVertexStorageBuffers            = GetFunction(Library, "SDL_BindGPUVertexStorageBuffers")
        pBindGPUFragmentStorageBuffers          = GetFunction(Library, "SDL_BindGPUFragmentStorageBuffers")
        pBindGPUVertexStorageTextures           = GetFunction(Library, "SDL_BindGPUVertexStorageTextures")
        pBindGPUFragmentStorageTextures         = GetFunction(Library, "SDL_BindGPUFragmentStorageTextures")
        pBindGPUIndexBuffer                     = GetFunction(Library, "SDL_BindGPUIndexBuffer")
        pDrawGPUIndexedPrimitives               = GetFunction(Library, "SDL_DrawGPUIndexedPrimitives")

        pPushGPUVertexUniformData               = GetFunction(Library, "SDL_PushGPUVertexUniformData")
        pPushGPUFragmentUniformData             = GetFunction(Library, "SDL_PushGPUFragmentUniformData")
        pPushGPUComputeUniformData              = GetFunction(Library, "SDL_PushGPUComputeUniformData")
        pCreateGPUComputePipeline               = GetFunction(Library, "SDL_CreateGPUComputePipeline")
        pReleaseGPUComputePipeline              = GetFunction(Library, "SDL_ReleaseGPUComputePipeline")
        pBeginGPUComputePass                    = GetFunction(Library, "SDL_BeginGPUComputePass")
        pEndGPUComputePass                      = GetFunction(Library, "SDL_EndGPUComputePass")
        pBindGPUComputePipeline                 = GetFunction(Library, "SDL_BindGPUComputePipeline")
        pDispatchGPUCompute                     = GetFunction(Library, "SDL_DispatchGPUCompute")
        pDispatchGPUComputeIndirect             = GetFunction(Library, "SDL_DispatchGPUComputeIndirect")
        pBindGPUComputeStorageBuffers           = GetFunction(Library, "SDL_BindGPUComputeStorageBuffers")
        pBindGPUComputeStorageTextures          = GetFunction(Library, "SDL_BindGPUComputeStorageTextures")

        pGPUSupportsShaderFormats               = GetFunction(Library, "SDL_GPUSupportsShaderFormats")
        pGPUSupportsProperties                  = GetFunction(Library, "SDL_GPUSupportsProperties")
        pGPUTextureSupportsFormat               = GetFunction(Library, "SDL_GPUTextureSupportsFormat")
        pGPUTextureSupportsSampleCount          = GetFunction(Library, "SDL_GPUTextureSupportsSampleCount")
        pGPUTextureFormatTexelBlockSize         = GetFunction(Library, "SDL_GPUTextureFormatTexelBlockSize")
        pSetGPUStencilReference                 = GetFunction(Library, "SDL_SetGPUStencilReference")
        pSetGPUBlendConstants                   = GetFunction(Library, "SDL_SetGPUBlendConstants")

        pDownloadFromGPUBuffer                  = GetFunction(Library, "SDL_DownloadFromGPUBuffer")
        pCopyGPUBufferToBuffer                  = GetFunction(Library, "SDL_CopyGPUBufferToBuffer")
        pCopyGPUTextureToTexture                = GetFunction(Library, "SDL_CopyGPUTextureToTexture")
        pDrawGPUPrimitivesIndirect              = GetFunction(Library, "SDL_DrawGPUPrimitivesIndirect")
        pDrawGPUIndexedPrimitivesIndirect       = GetFunction(Library, "SDL_DrawGPUIndexedPrimitivesIndirect")
        pBindGPUComputeSamplers                 = GetFunction(Library, "SDL_BindGPUComputeSamplers")
        pPushGPUDebugGroup                      = GetFunction(Library, "SDL_PushGPUDebugGroup")
        pPopGPUDebugGroup                       = GetFunction(Library, "SDL_PopGPUDebugGroup")
        pInsertGPUDebugLabel                    = GetFunction(Library, "SDL_InsertGPUDebugLabel")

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


    ;{ Public - Video (Phase 1)
    Procedure.l GetNumVideoDrivers()
        ProcedureReturn pGetNumVideoDrivers()
    EndProcedure

    Procedure.s GetVideoDriver(Index.l)
        Protected *Cstr = pGetVideoDriver(Index)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetCurrentVideoDriver()
        Protected *Cstr = pGetCurrentVideoDriver()
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.i GetDisplays(*OutCount)
        ProcedureReturn pGetDisplays(*OutCount)
    EndProcedure

    Procedure.l GetPrimaryDisplay()
        ProcedureReturn pGetPrimaryDisplay()
    EndProcedure

    Procedure.s GetDisplayName(DisplayID.l)
        Protected *Cstr = pGetDisplayName(DisplayID)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.b GetDisplayBounds(DisplayID.l, *OutRect.SDL_Rect)
        ProcedureReturn pGetDisplayBounds(DisplayID, *OutRect)
    EndProcedure

    Procedure.b GetDisplayUsableBounds(DisplayID.l, *OutRect.SDL_Rect)
        ProcedureReturn pGetDisplayUsableBounds(DisplayID, *OutRect)
    EndProcedure

    Procedure.i GetCurrentDisplayMode(DisplayID.l)
        ProcedureReturn pGetCurrentDisplayMode(DisplayID)
    EndProcedure

    Procedure.i GetDesktopDisplayMode(DisplayID.l)
        ProcedureReturn pGetDesktopDisplayMode(DisplayID)
    EndProcedure

    Procedure.l GetDisplayForWindow(*Window)
        ProcedureReturn pGetDisplayForWindow(*Window)
    EndProcedure

    Procedure.i CreateWindow(Title.s, W.l, H.l, Flags.q)
        ProcedureReturn pCreateWindow(Title, W, H, Flags)
    EndProcedure

    Procedure DestroyWindow(*Window)
        pDestroyWindow(*Window)
    EndProcedure

    Procedure.i GetWindows(*OutCount)
        ProcedureReturn pGetWindows(*OutCount)
    EndProcedure

    Procedure.l GetWindowID(*Window)
        ProcedureReturn pGetWindowID(*Window)
    EndProcedure

    Procedure.i GetWindowFromID(WindowID.l)
        ProcedureReturn pGetWindowFromID(WindowID)
    EndProcedure

    Procedure.s WindowGetTitle(*Window)
        Protected *Cstr = pGetWindowTitle(*Window)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.b WindowSetTitle(*Window, Title.s)
        ProcedureReturn pSetWindowTitle(*Window, Title)
    EndProcedure

    Procedure.b GetWindowSize(*Window, *OutW, *OutH)
        ProcedureReturn pGetWindowSize(*Window, *OutW, *OutH)
    EndProcedure

    Procedure.b SetWindowSize(*Window, W.l, H.l)
        ProcedureReturn pSetWindowSize(*Window, W, H)
    EndProcedure

    Procedure.b GetWindowSizeInPixels(*Window, *OutW, *OutH)
        ProcedureReturn pGetWindowSizeInPixels(*Window, *OutW, *OutH)
    EndProcedure

    Procedure.b GetWindowPosition(*Window, *OutX, *OutY)
        ProcedureReturn pGetWindowPosition(*Window, *OutX, *OutY)
    EndProcedure

    Procedure.b SetWindowPosition(*Window, X.l, Y.l)
        ProcedureReturn pSetWindowPosition(*Window, X, Y)
    EndProcedure

    Procedure.q GetWindowFlags(*Window)
        ProcedureReturn pGetWindowFlags(*Window)
    EndProcedure

    Procedure.f GetWindowDisplayScale(*Window)
        ProcedureReturn pGetWindowDisplayScale(*Window)
    EndProcedure

    Procedure.b ShowWindow(*Window)
        ProcedureReturn pShowWindow(*Window)
    EndProcedure

    Procedure.b WindowHide(*Window)
        ProcedureReturn pHideWindow(*Window)
    EndProcedure

    Procedure.b RaiseWindow(*Window)
        ProcedureReturn pRaiseWindow(*Window)
    EndProcedure

    Procedure.b MaximizeWindow(*Window)
        ProcedureReturn pMaximizeWindow(*Window)
    EndProcedure

    Procedure.b MinimizeWindow(*Window)
        ProcedureReturn pMinimizeWindow(*Window)
    EndProcedure

    Procedure.b RestoreWindow(*Window)
        ProcedureReturn pRestoreWindow(*Window)
    EndProcedure

    Procedure.b SetWindowResizable(*Window, Resizable.b)
        ProcedureReturn pSetWindowResizable(*Window, Resizable)
    EndProcedure

    Procedure.b SetWindowFullscreen(*Window, Fullscreen.b)
        ProcedureReturn pSetWindowFullscreen(*Window, Fullscreen)
    EndProcedure

    Procedure.b SetWindowBordered(*Window, Bordered.b)
        ProcedureReturn pSetWindowBordered(*Window, Bordered)
    EndProcedure

    Procedure.i GetWindowSurface(*Window)
        ProcedureReturn pGetWindowSurface(*Window)
    EndProcedure

    Procedure.b UpdateWindowSurface(*Window)
        ProcedureReturn pUpdateWindowSurface(*Window)
    EndProcedure

    Procedure.b DestroyWindowSurface(*Window)
        ProcedureReturn pDestroyWindowSurface(*Window)
    EndProcedure

    Procedure.b FillSurfaceRect(*Surface, *Rect.SDL_Rect, MappedColor.l)
        ProcedureReturn pFillSurfaceRect(*Surface, *Rect, MappedColor)
    EndProcedure

    Procedure.l MapSurfaceRGB(*Surface, R.b, G.b, B.b)
        ProcedureReturn pMapSurfaceRGB(*Surface, R, G, B)
    EndProcedure

    Procedure.l MapSurfaceRGBA(*Surface, R.b, G.b, B.b, A.b)
        ProcedureReturn pMapSurfaceRGBA(*Surface, R, G, B, A)
    EndProcedure
    ;}


    ;{ Public - Renderer (Phase 2)
    Procedure.l GetNumRenderDrivers()
        ProcedureReturn pGetNumRenderDrivers()
    EndProcedure

    Procedure.s GetRenderDriver(Index.l)
        Protected *Cstr = pGetRenderDriver(Index)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.i CreateRenderer(*Window, Name.s)
        If Len(Name) = 0
            ProcedureReturn pCreateRenderer(*Window, 0)
        EndIf
        Protected ByteCount.l = StringByteLength(Name, #PB_UTF8) + 1
        Protected *Buf = AllocateMemory(ByteCount)
        PokeS(*Buf, Name, ByteCount, #PB_UTF8)
        Protected.i Result = pCreateRenderer(*Window, *Buf)
        FreeMemory(*Buf)
        ProcedureReturn Result
    EndProcedure

    Procedure.b CreateWindowAndRenderer(Title.s, W.l, H.l, WindowFlags.q, *OutWindow, *OutRenderer)
        ProcedureReturn pCreateWindowAndRenderer(Title, W, H, WindowFlags, *OutWindow, *OutRenderer)
    EndProcedure

    Procedure.i CreateSoftwareRenderer(*Surface)
        ProcedureReturn pCreateSoftwareRenderer(*Surface)
    EndProcedure

    Procedure DestroyRenderer(*Renderer)
        pDestroyRenderer(*Renderer)
    EndProcedure

    Procedure.i GetRenderer(*Window)
        ProcedureReturn pGetRenderer(*Window)
    EndProcedure

    Procedure.i GetRenderWindow(*Renderer)
        ProcedureReturn pGetRenderWindow(*Renderer)
    EndProcedure

    Procedure.s GetRendererName(*Renderer)
        Protected *Cstr = pGetRendererName(*Renderer)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetRendererProperties(*Renderer)
        ProcedureReturn pGetRendererProperties(*Renderer)
    EndProcedure

    Procedure.b FlushRenderer(*Renderer)
        ProcedureReturn pFlushRenderer(*Renderer)
    EndProcedure

    Procedure.b SetRenderDrawColor(*Renderer, R.b, G.b, B.b, A.b)
        ProcedureReturn pSetRenderDrawColor(*Renderer, R, G, B, A)
    EndProcedure

    Procedure.b GetRenderDrawColor(*Renderer, *OutR, *OutG, *OutB, *OutA)
        ProcedureReturn pGetRenderDrawColor(*Renderer, *OutR, *OutG, *OutB, *OutA)
    EndProcedure

    Procedure.b SetRenderDrawBlendMode(*Renderer, BlendMode.l)
        ProcedureReturn pSetRenderDrawBlendMode(*Renderer, BlendMode)
    EndProcedure

    Procedure.b GetRenderDrawBlendMode(*Renderer, *OutBlendMode)
        ProcedureReturn pGetRenderDrawBlendMode(*Renderer, *OutBlendMode)
    EndProcedure

    Procedure.b SetRenderVSync(*Renderer, VSync.l)
        ProcedureReturn pSetRenderVSync(*Renderer, VSync)
    EndProcedure

    Procedure.b GetRenderVSync(*Renderer, *OutVSync)
        ProcedureReturn pGetRenderVSync(*Renderer, *OutVSync)
    EndProcedure

    Procedure.b RenderClear(*Renderer)
        ProcedureReturn pRenderClear(*Renderer)
    EndProcedure

    Procedure.b RenderPresent(*Renderer)
        ProcedureReturn pRenderPresent(*Renderer)
    EndProcedure

    Procedure.b RenderPoint(*Renderer, X.f, Y.f)
        ProcedureReturn pRenderPoint(*Renderer, X, Y)
    EndProcedure

    Procedure.b RenderPoints(*Renderer, *Points.SDL_FPoint, Count.l)
        ProcedureReturn pRenderPoints(*Renderer, *Points, Count)
    EndProcedure

    Procedure.b RenderLine(*Renderer, X1.f, Y1.f, X2.f, Y2.f)
        ProcedureReturn pRenderLine(*Renderer, X1, Y1, X2, Y2)
    EndProcedure

    Procedure.b RenderLines(*Renderer, *Points.SDL_FPoint, Count.l)
        ProcedureReturn pRenderLines(*Renderer, *Points, Count)
    EndProcedure

    Procedure.b RenderRect(*Renderer, *Rect.SDL_FRect)
        ProcedureReturn pRenderRect(*Renderer, *Rect)
    EndProcedure

    Procedure.b RenderRects(*Renderer, *Rects.SDL_FRect, Count.l)
        ProcedureReturn pRenderRects(*Renderer, *Rects, Count)
    EndProcedure

    Procedure.b RenderFillRect(*Renderer, *Rect.SDL_FRect)
        ProcedureReturn pRenderFillRect(*Renderer, *Rect)
    EndProcedure

    Procedure.b RenderFillRects(*Renderer, *Rects.SDL_FRect, Count.l)
        ProcedureReturn pRenderFillRects(*Renderer, *Rects, Count)
    EndProcedure

    Procedure.b RenderDebugText(*Renderer, X.f, Y.f, Str.s)
        ProcedureReturn pRenderDebugText(*Renderer, X, Y, Str)
    EndProcedure

    Procedure.b SetRenderViewport(*Renderer, *Rect.SDL_Rect)
        ProcedureReturn pSetRenderViewport(*Renderer, *Rect)
    EndProcedure

    Procedure.b GetRenderViewport(*Renderer, *OutRect.SDL_Rect)
        ProcedureReturn pGetRenderViewport(*Renderer, *OutRect)
    EndProcedure

    Procedure.b RenderViewportSet(*Renderer)
        ProcedureReturn pRenderViewportSet(*Renderer)
    EndProcedure

    Procedure.b SetRenderClipRect(*Renderer, *Rect.SDL_Rect)
        ProcedureReturn pSetRenderClipRect(*Renderer, *Rect)
    EndProcedure

    Procedure.b GetRenderClipRect(*Renderer, *OutRect.SDL_Rect)
        ProcedureReturn pGetRenderClipRect(*Renderer, *OutRect)
    EndProcedure

    Procedure.b RenderClipEnabled(*Renderer)
        ProcedureReturn pRenderClipEnabled(*Renderer)
    EndProcedure

    Procedure.b SetRenderScale(*Renderer, ScaleX.f, ScaleY.f)
        ProcedureReturn pSetRenderScale(*Renderer, ScaleX, ScaleY)
    EndProcedure

    Procedure.b GetRenderScale(*Renderer, *OutScaleX, *OutScaleY)
        ProcedureReturn pGetRenderScale(*Renderer, *OutScaleX, *OutScaleY)
    EndProcedure

    Procedure.b SetRenderLogicalPresentation(*Renderer, W.l, H.l, Mode.l)
        ProcedureReturn pSetRenderLogicalPresentation(*Renderer, W, H, Mode)
    EndProcedure

    Procedure.b GetRenderLogicalPresentation(*Renderer, *OutW, *OutH, *OutMode)
        ProcedureReturn pGetRenderLogicalPresentation(*Renderer, *OutW, *OutH, *OutMode)
    EndProcedure

    Procedure.b GetRenderOutputSize(*Renderer, *OutW, *OutH)
        ProcedureReturn pGetRenderOutputSize(*Renderer, *OutW, *OutH)
    EndProcedure

    Procedure.b GetCurrentRenderOutputSize(*Renderer, *OutW, *OutH)
        ProcedureReturn pGetCurrentRenderOutputSize(*Renderer, *OutW, *OutH)
    EndProcedure

    Procedure.b RenderCoordinatesFromWindow(*Renderer, WinX.f, WinY.f, *OutX, *OutY)
        ProcedureReturn pRenderCoordinatesFromWindow(*Renderer, WinX, WinY, *OutX, *OutY)
    EndProcedure

    Procedure.b RenderCoordinatesToWindow(*Renderer, X.f, Y.f, *OutWinX, *OutWinY)
        ProcedureReturn pRenderCoordinatesToWindow(*Renderer, X, Y, *OutWinX, *OutWinY)
    EndProcedure

    Procedure.b ConvertEventToRenderCoordinates(*Renderer, *Event.SDL_Event)
        ProcedureReturn pConvertEventToRenderCoordinates(*Renderer, *Event)
    EndProcedure

    Procedure.b SetRenderTarget(*Renderer, *Texture)
        ProcedureReturn pSetRenderTarget(*Renderer, *Texture)
    EndProcedure

    Procedure.i GetRenderTarget(*Renderer)
        ProcedureReturn pGetRenderTarget(*Renderer)
    EndProcedure

    Procedure.i RenderReadPixels(*Renderer, *Rect.SDL_Rect)
        ProcedureReturn pRenderReadPixels(*Renderer, *Rect)
    EndProcedure

    Procedure.i TextureCreate(*Renderer, PixelFormat.l, Access.l, W.l, H.l)
        ProcedureReturn pCreateTexture(*Renderer, PixelFormat, Access, W, H)
    EndProcedure

    Procedure.i CreateTextureFromSurface(*Renderer, *Surface)
        ProcedureReturn pCreateTextureFromSurface(*Renderer, *Surface)
    EndProcedure

    Procedure DestroyTexture(*Texture)
        pDestroyTexture(*Texture)
    EndProcedure

    Procedure.b GetTextureSize(*Texture, *OutW, *OutH)
        ProcedureReturn pGetTextureSize(*Texture, *OutW, *OutH)
    EndProcedure

    Procedure.l GetTextureProperties(*Texture)
        ProcedureReturn pGetTextureProperties(*Texture)
    EndProcedure

    Procedure.i GetRendererFromTexture(*Texture)
        ProcedureReturn pGetRendererFromTexture(*Texture)
    EndProcedure

    Procedure.b SetTextureBlendMode(*Texture, BlendMode.l)
        ProcedureReturn pSetTextureBlendMode(*Texture, BlendMode)
    EndProcedure

    Procedure.b GetTextureBlendMode(*Texture, *OutBlendMode)
        ProcedureReturn pGetTextureBlendMode(*Texture, *OutBlendMode)
    EndProcedure

    Procedure.b SetTextureAlphaMod(*Texture, Alpha.b)
        ProcedureReturn pSetTextureAlphaMod(*Texture, Alpha)
    EndProcedure

    Procedure.b GetTextureAlphaMod(*Texture, *OutAlpha)
        ProcedureReturn pGetTextureAlphaMod(*Texture, *OutAlpha)
    EndProcedure

    Procedure.b SetTextureColorMod(*Texture, R.b, G.b, B.b)
        ProcedureReturn pSetTextureColorMod(*Texture, R, G, B)
    EndProcedure

    Procedure.b GetTextureColorMod(*Texture, *OutR, *OutG, *OutB)
        ProcedureReturn pGetTextureColorMod(*Texture, *OutR, *OutG, *OutB)
    EndProcedure

    Procedure.b SetTextureScaleMode(*Texture, ScaleMode.l)
        ProcedureReturn pSetTextureScaleMode(*Texture, ScaleMode)
    EndProcedure

    Procedure.b GetTextureScaleMode(*Texture, *OutScaleMode)
        ProcedureReturn pGetTextureScaleMode(*Texture, *OutScaleMode)
    EndProcedure

    Procedure.b SetRenderTextureAddressMode(*Renderer, UMode.l, VMode.l)
        ProcedureReturn pSetRenderTextureAddressMode(*Renderer, UMode, VMode)
    EndProcedure

    Procedure.b GetRenderTextureAddressMode(*Renderer, *OutUMode, *OutVMode)
        ProcedureReturn pGetRenderTextureAddressMode(*Renderer, *OutUMode, *OutVMode)
    EndProcedure

    Procedure.b UpdateTexture(*Texture, *Rect.SDL_Rect, *Pixels, Pitch.l)
        ProcedureReturn pUpdateTexture(*Texture, *Rect, *Pixels, Pitch)
    EndProcedure

    Procedure.b LockTexture(*Texture, *Rect.SDL_Rect, *OutPixelsPtr, *OutPitch)
        ProcedureReturn pLockTexture(*Texture, *Rect, *OutPixelsPtr, *OutPitch)
    EndProcedure

    Procedure.b LockTextureToSurface(*Texture, *Rect.SDL_Rect, *OutSurfacePtr)
        ProcedureReturn pLockTextureToSurface(*Texture, *Rect, *OutSurfacePtr)
    EndProcedure

    Procedure UnlockTexture(*Texture)
        pUnlockTexture(*Texture)
    EndProcedure

    Procedure.b RenderTexture(*Renderer, *Texture, *SrcRect.SDL_FRect, *DstRect.SDL_FRect)
        ProcedureReturn pRenderTexture(*Renderer, *Texture, *SrcRect, *DstRect)
    EndProcedure

    Procedure.b RenderTextureRotated(*Renderer, *Texture, *SrcRect.SDL_FRect, *DstRect.SDL_FRect, Angle.d, *Center.SDL_FPoint, Flip.l)
        ProcedureReturn pRenderTextureRotated(*Renderer, *Texture, *SrcRect, *DstRect, Angle, *Center, Flip)
    EndProcedure

    Procedure.b RenderTextureTiled(*Renderer, *Texture, *SrcRect.SDL_FRect, Scale.f, *DstRect.SDL_FRect)
        ProcedureReturn pRenderTextureTiled(*Renderer, *Texture, *SrcRect, Scale, *DstRect)
    EndProcedure

    Procedure.b RenderTextureAffine(*Renderer, *Texture, *SrcRect.SDL_FRect, *Origin.SDL_FPoint, *Right.SDL_FPoint, *Down.SDL_FPoint)
        ProcedureReturn pRenderTextureAffine(*Renderer, *Texture, *SrcRect, *Origin, *Right, *Down)
    EndProcedure
    ;}


    ;{ Public - Audio (Phase A)
    Procedure.l GetNumAudioDrivers()
        ProcedureReturn pGetNumAudioDrivers()
    EndProcedure

    Procedure.s GetAudioDriver(Index.l)
        Protected *Cstr = pGetAudioDriver(Index)
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetCurrentAudioDriver()
        Protected *Cstr = pGetCurrentAudioDriver()
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.i GetAudioPlaybackDevices(*OutCount)
        ; Returns an SDL-allocated SDL_AudioDeviceID[] of *OutCount entries.
        ; Caller must FreeMem() the pointer when done.
        ProcedureReturn pGetAudioPlaybackDevices(*OutCount)
    EndProcedure

    Procedure.s GetAudioDeviceName(DeviceID.l)
        ; SDL owns the returned string; do not free it.
        Protected *Cstr = pGetAudioDeviceName(DeviceID)
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.i OpenAudioDeviceStream(DeviceID.l, *Spec.SDL_AudioSpec, *Callback, *UserData)
        ; Callback may be 0 (just push data manually). Returns *SDL_AudioStream.
        ; Note: the device starts PAUSED - call ResumeAudioStreamDevice to play.
        ProcedureReturn pOpenAudioDeviceStream(DeviceID, *Spec, *Callback, *UserData)
    EndProcedure

    Procedure DestroyAudioStream(*Stream)
        pDestroyAudioStream(*Stream)
    EndProcedure

    Procedure.l GetAudioStreamDevice(*Stream)
        ProcedureReturn pGetAudioStreamDevice(*Stream)
    EndProcedure

    Procedure.b PutAudioStreamData(*Stream, *Buf, Len.l)
        ProcedureReturn pPutAudioStreamData(*Stream, *Buf, Len)
    EndProcedure

    Procedure.l GetAudioStreamQueued(*Stream)
        ProcedureReturn pGetAudioStreamQueued(*Stream)
    EndProcedure

    Procedure.b FlushAudioStream(*Stream)
        ProcedureReturn pFlushAudioStream(*Stream)
    EndProcedure

    Procedure.b PauseAudioStreamDevice(*Stream)
        ProcedureReturn pPauseAudioStreamDevice(*Stream)
    EndProcedure

    Procedure.b ResumeAudioStreamDevice(*Stream)
        ProcedureReturn pResumeAudioStreamDevice(*Stream)
    EndProcedure

    Procedure.b AudioStreamDevicePaused(*Stream)
        ProcedureReturn pAudioStreamDevicePaused(*Stream)
    EndProcedure

    ; --- Phase B ---
    Procedure.b LoadWAV(Path.s, *OutSpec.SDL_AudioSpec, *OutBuf, *OutLen)
        ; SDL allocates the sample buffer; caller frees with FreeMem(PeekI(*OutBuf)).
        ProcedureReturn pLoadWAV(Path, *OutSpec, *OutBuf, *OutLen)
    EndProcedure

    Procedure.b ConvertAudioSamples(*SrcSpec.SDL_AudioSpec, *SrcData, SrcLen.l, *DstSpec.SDL_AudioSpec, *OutBuf, *OutLen)
        ; Output is SDL-allocated; caller frees with FreeMem(PeekI(*OutBuf)).
        ProcedureReturn pConvertAudioSamples(*SrcSpec, *SrcData, SrcLen, *DstSpec, *OutBuf, *OutLen)
    EndProcedure

    Procedure.l GetSilenceValueForFormat(Format.l)
        ProcedureReturn pGetSilenceValueForFormat(Format)
    EndProcedure

    Procedure.s GetAudioFormatName(Format.l)
        ; SDL owns the returned string (static names like "SDL_AUDIO_F32LE").
        Protected *Cstr = pGetAudioFormatName(Format)
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    ; --- Phase C ---
    Procedure.l OpenAudioDevice(DeviceID.l, *Spec.SDL_AudioSpec)
        ProcedureReturn pOpenAudioDevice(DeviceID, *Spec)
    EndProcedure

    Procedure CloseAudioDevice(DeviceID.l)
        pCloseAudioDevice(DeviceID)
    EndProcedure

    Procedure.b IsAudioDevicePhysical(DeviceID.l)
        ProcedureReturn pIsAudioDevicePhysical(DeviceID)
    EndProcedure

    Procedure.b IsAudioDevicePlayback(DeviceID.l)
        ProcedureReturn pIsAudioDevicePlayback(DeviceID)
    EndProcedure

    Procedure.i CreateAudioStream(*SrcSpec.SDL_AudioSpec, *DstSpec.SDL_AudioSpec)
        ProcedureReturn pCreateAudioStream(*SrcSpec, *DstSpec)
    EndProcedure

    Procedure.b BindAudioStream(DeviceID.l, *Stream)
        ProcedureReturn pBindAudioStream(DeviceID, *Stream)
    EndProcedure

    Procedure.b BindAudioStreams(DeviceID.l, *StreamsArray, NumStreams.l)
        ProcedureReturn pBindAudioStreams(DeviceID, *StreamsArray, NumStreams)
    EndProcedure

    Procedure UnbindAudioStream(*Stream)
        pUnbindAudioStream(*Stream)
    EndProcedure

    Procedure UnbindAudioStreams(*StreamsArray, NumStreams.l)
        pUnbindAudioStreams(*StreamsArray, NumStreams)
    EndProcedure

    Procedure.b GetAudioStreamFormat(*Stream, *OutSrcSpec.SDL_AudioSpec, *OutDstSpec.SDL_AudioSpec)
        ProcedureReturn pGetAudioStreamFormat(*Stream, *OutSrcSpec, *OutDstSpec)
    EndProcedure

    Procedure.b SetAudioStreamFormat(*Stream, *SrcSpec.SDL_AudioSpec, *DstSpec.SDL_AudioSpec)
        ProcedureReturn pSetAudioStreamFormat(*Stream, *SrcSpec, *DstSpec)
    EndProcedure

    Procedure.f GetAudioStreamFrequencyRatio(*Stream)
        ProcedureReturn pGetAudioStreamFrequencyRatio(*Stream)
    EndProcedure

    Procedure.b SetAudioStreamFrequencyRatio(*Stream, Ratio.f)
        ProcedureReturn pSetAudioStreamFrequencyRatio(*Stream, Ratio)
    EndProcedure

    Procedure.f GetAudioDeviceGain(DeviceID.l)
        ProcedureReturn pGetAudioDeviceGain(DeviceID)
    EndProcedure

    Procedure.b SetAudioDeviceGain(DeviceID.l, Gain.f)
        ProcedureReturn pSetAudioDeviceGain(DeviceID, Gain)
    EndProcedure

    Procedure.f GetAudioStreamGain(*Stream)
        ProcedureReturn pGetAudioStreamGain(*Stream)
    EndProcedure

    Procedure.b SetAudioStreamGain(*Stream, Gain.f)
        ProcedureReturn pSetAudioStreamGain(*Stream, Gain)
    EndProcedure

    Procedure.b MixAudio(*Dst, *Src, Format.l, Len.l, Volume.f)
        ProcedureReturn pMixAudio(*Dst, *Src, Format, Len, Volume)
    EndProcedure

    Procedure.l GetAudioStreamProperties(*Stream)
        ProcedureReturn pGetAudioStreamProperties(*Stream)
    EndProcedure

    ; --- Phase D ---
    Procedure.i GetAudioRecordingDevices(*OutCount)
        ProcedureReturn pGetAudioRecordingDevices(*OutCount)
    EndProcedure

    Procedure.i GetAudioDeviceChannelMap(DeviceID.l, *OutCount)
        ProcedureReturn pGetAudioDeviceChannelMap(DeviceID, *OutCount)
    EndProcedure

    Procedure.i GetAudioStreamInputChannelMap(*Stream, *OutCount)
        ProcedureReturn pGetAudioStreamInputChannelMap(*Stream, *OutCount)
    EndProcedure

    Procedure.b SetAudioStreamInputChannelMap(*Stream, *ChMap, Count.l)
        ProcedureReturn pSetAudioStreamInputChannelMap(*Stream, *ChMap, Count)
    EndProcedure

    Procedure.i GetAudioStreamOutputChannelMap(*Stream, *OutCount)
        ProcedureReturn pGetAudioStreamOutputChannelMap(*Stream, *OutCount)
    EndProcedure

    Procedure.b SetAudioStreamOutputChannelMap(*Stream, *ChMap, Count.l)
        ProcedureReturn pSetAudioStreamOutputChannelMap(*Stream, *ChMap, Count)
    EndProcedure

    Procedure.b LockAudioStream(*Stream)
        ProcedureReturn pLockAudioStream(*Stream)
    EndProcedure

    Procedure.b UnlockAudioStream(*Stream)
        ProcedureReturn pUnlockAudioStream(*Stream)
    EndProcedure

    Procedure.b ClearAudioStream(*Stream)
        ProcedureReturn pClearAudioStream(*Stream)
    EndProcedure

    Procedure.b SetAudioStreamGetCallback(*Stream, *Callback, *UserData)
        ProcedureReturn pSetAudioStreamGetCallback(*Stream, *Callback, *UserData)
    EndProcedure

    Procedure.b SetAudioStreamPutCallback(*Stream, *Callback, *UserData)
        ProcedureReturn pSetAudioStreamPutCallback(*Stream, *Callback, *UserData)
    EndProcedure

    Procedure.b SetAudioPostmixCallback(DeviceID.l, *Callback, *UserData)
        ProcedureReturn pSetAudioPostmixCallback(DeviceID, *Callback, *UserData)
    EndProcedure
    ;}


    ;{ Public - Timer (SDL_timer.h)
    Procedure.q GetTicks()
        ProcedureReturn pGetTicks()
    EndProcedure

    Procedure.q GetTicksNS()
        ProcedureReturn pGetTicksNS()
    EndProcedure

    Procedure.q GetPerformanceCounter()
        ProcedureReturn pGetPerformanceCounter()
    EndProcedure

    Procedure.q GetPerformanceFrequency()
        ProcedureReturn pGetPerformanceFrequency()
    EndProcedure

    Procedure DelayMs(Ms.l)
        pDelay(Ms)
    EndProcedure

    Procedure DelayNS(Ns.q)
        pDelayNS(Ns)
    EndProcedure

    Procedure DelayPrecise(Ns.q)
        pDelayPrecise(Ns)
    EndProcedure

    Procedure.l AddTimer(Interval.l, *Callback, *UserData)
        ProcedureReturn pAddTimer(Interval, *Callback, *UserData)
    EndProcedure

    Procedure.l AddTimerNS(Interval.q, *Callback, *UserData)
        ProcedureReturn pAddTimerNS(Interval, *Callback, *UserData)
    EndProcedure

    Procedure.b RemoveTimer(TimerID.l)
        ProcedureReturn pRemoveTimer(TimerID)
    EndProcedure
    ;}


    ;{ Public - IOStream (SDL_iostream.h)
    Procedure.i IOFromFile(Path.s, Mode.s)
        ProcedureReturn pIOFromFile(Path, Mode)
    EndProcedure

    Procedure.i IOFromMem(*Mem, Size.q)
        ProcedureReturn pIOFromMem(*Mem, Size)
    EndProcedure

    Procedure.i IOFromConstMem(*Mem, Size.q)
        ProcedureReturn pIOFromConstMem(*Mem, Size)
    EndProcedure

    Procedure.i IOFromDynamicMem()
        ProcedureReturn pIOFromDynamicMem()
    EndProcedure

    Procedure.i OpenIO(*Interface.SDL_IOStreamInterface, *UserData)
        ProcedureReturn pOpenIO(*Interface, *UserData)
    EndProcedure

    Procedure.b CloseIO(*Context)
        ProcedureReturn pCloseIO(*Context)
    EndProcedure

    Procedure.l GetIOProperties(*Context)
        ProcedureReturn pGetIOProperties(*Context)
    EndProcedure

    Procedure.l GetIOStatus(*Context)
        ProcedureReturn pGetIOStatus(*Context)
    EndProcedure

    Procedure.q GetIOSize(*Context)
        ProcedureReturn pGetIOSize(*Context)
    EndProcedure

    Procedure.q SeekIO(*Context, Offset.q, Whence.l)
        ProcedureReturn pSeekIO(*Context, Offset, Whence)
    EndProcedure

    Procedure.q TellIO(*Context)
        ProcedureReturn pTellIO(*Context)
    EndProcedure

    Procedure.q ReadIO(*Context, *Ptr, Size.q)
        ProcedureReturn pReadIO(*Context, *Ptr, Size)
    EndProcedure

    Procedure.q WriteIO(*Context, *Ptr, Size.q)
        ProcedureReturn pWriteIO(*Context, *Ptr, Size)
    EndProcedure

    Procedure.b FlushIO(*Context)
        ProcedureReturn pFlushIO(*Context)
    EndProcedure

    Procedure.i LoadFile(Path.s, *OutSize)
        ProcedureReturn pLoadFile(Path, *OutSize)
    EndProcedure

    Procedure.i LoadFile_IO(*Src, *OutSize, CloseIO.b)
        ProcedureReturn pLoadFile_IO(*Src, *OutSize, CloseIO)
    EndProcedure

    Procedure.b SaveFile(Path.s, *Data, DataSize.q)
        ProcedureReturn pSaveFile(Path, *Data, DataSize)
    EndProcedure

    Procedure.b SaveFile_IO(*Src, *Data, DataSize.q, CloseIO.b)
        ProcedureReturn pSaveFile_IO(*Src, *Data, DataSize, CloseIO)
    EndProcedure

    Procedure.b ReadU8(*Src, *Out)
        ProcedureReturn pReadU8(*Src, *Out)
    EndProcedure

    Procedure.b ReadS8(*Src, *Out)
        ProcedureReturn pReadS8(*Src, *Out)
    EndProcedure

    Procedure.b ReadU16LE(*Src, *Out)
        ProcedureReturn pReadU16LE(*Src, *Out)
    EndProcedure

    Procedure.b ReadS16LE(*Src, *Out)
        ProcedureReturn pReadS16LE(*Src, *Out)
    EndProcedure

    Procedure.b ReadU16BE(*Src, *Out)
        ProcedureReturn pReadU16BE(*Src, *Out)
    EndProcedure

    Procedure.b ReadS16BE(*Src, *Out)
        ProcedureReturn pReadS16BE(*Src, *Out)
    EndProcedure

    Procedure.b ReadU32LE(*Src, *Out)
        ProcedureReturn pReadU32LE(*Src, *Out)
    EndProcedure

    Procedure.b ReadS32LE(*Src, *Out)
        ProcedureReturn pReadS32LE(*Src, *Out)
    EndProcedure

    Procedure.b ReadU32BE(*Src, *Out)
        ProcedureReturn pReadU32BE(*Src, *Out)
    EndProcedure

    Procedure.b ReadS32BE(*Src, *Out)
        ProcedureReturn pReadS32BE(*Src, *Out)
    EndProcedure

    Procedure.b ReadU64LE(*Src, *Out)
        ProcedureReturn pReadU64LE(*Src, *Out)
    EndProcedure

    Procedure.b ReadS64LE(*Src, *Out)
        ProcedureReturn pReadS64LE(*Src, *Out)
    EndProcedure

    Procedure.b ReadU64BE(*Src, *Out)
        ProcedureReturn pReadU64BE(*Src, *Out)
    EndProcedure

    Procedure.b ReadS64BE(*Src, *Out)
        ProcedureReturn pReadS64BE(*Src, *Out)
    EndProcedure

    Procedure.b WriteU8(*Dst, Value.a)
        ProcedureReturn pWriteU8(*Dst, Value)
    EndProcedure

    Procedure.b WriteS8(*Dst, Value.b)
        ProcedureReturn pWriteS8(*Dst, Value)
    EndProcedure

    Procedure.b WriteU16LE(*Dst, Value.u)
        ProcedureReturn pWriteU16LE(*Dst, Value)
    EndProcedure

    Procedure.b WriteS16LE(*Dst, Value.w)
        ProcedureReturn pWriteS16LE(*Dst, Value)
    EndProcedure

    Procedure.b WriteU16BE(*Dst, Value.u)
        ProcedureReturn pWriteU16BE(*Dst, Value)
    EndProcedure

    Procedure.b WriteS16BE(*Dst, Value.w)
        ProcedureReturn pWriteS16BE(*Dst, Value)
    EndProcedure

    Procedure.b WriteU32LE(*Dst, Value.l)
        ProcedureReturn pWriteU32LE(*Dst, Value)
    EndProcedure

    Procedure.b WriteS32LE(*Dst, Value.l)
        ProcedureReturn pWriteS32LE(*Dst, Value)
    EndProcedure

    Procedure.b WriteU32BE(*Dst, Value.l)
        ProcedureReturn pWriteU32BE(*Dst, Value)
    EndProcedure

    Procedure.b WriteS32BE(*Dst, Value.l)
        ProcedureReturn pWriteS32BE(*Dst, Value)
    EndProcedure

    Procedure.b WriteU64LE(*Dst, Value.q)
        ProcedureReturn pWriteU64LE(*Dst, Value)
    EndProcedure

    Procedure.b WriteS64LE(*Dst, Value.q)
        ProcedureReturn pWriteS64LE(*Dst, Value)
    EndProcedure

    Procedure.b WriteU64BE(*Dst, Value.q)
        ProcedureReturn pWriteU64BE(*Dst, Value)
    EndProcedure

    Procedure.b WriteS64BE(*Dst, Value.q)
        ProcedureReturn pWriteS64BE(*Dst, Value)
    EndProcedure

    Procedure.b LoadWAV_IO(*Src, CloseIO.b, *OutSpec.SDL_AudioSpec, *OutBuf, *OutLen)
        ProcedureReturn pLoadWAV_IO(*Src, CloseIO, *OutSpec, *OutBuf, *OutLen)
    EndProcedure
    ;}


    ;{ Public - Surface (SDL_surface.h)
    Procedure.i CreateSurface(W.l, H.l, Format.l)
        ProcedureReturn pCreateSurface(W, H, Format)
    EndProcedure

    Procedure.i CreateSurfaceFrom(W.l, H.l, Format.l, *Pixels, Pitch.l)
        ProcedureReturn pCreateSurfaceFrom(W, H, Format, *Pixels, Pitch)
    EndProcedure

    Procedure DestroySurface(*Surface)
        pDestroySurface(*Surface)
    EndProcedure

    Procedure.i DuplicateSurface(*Surface)
        ProcedureReturn pDuplicateSurface(*Surface)
    EndProcedure

    Procedure.i LoadBMP(Path.s)
        ProcedureReturn pLoadBMP(Path)
    EndProcedure

    Procedure.i LoadBMP_IO(*Src, CloseIO.b)
        ProcedureReturn pLoadBMP_IO(*Src, CloseIO)
    EndProcedure

    Procedure.b SaveBMP(*Surface.SDL_Surface, Path.s)
        ProcedureReturn pSaveBMP(*Surface, Path)
    EndProcedure

    Procedure.b SaveBMP_IO(*Surface.SDL_Surface, *Dst, CloseIO.b)
        ProcedureReturn pSaveBMP_IO(*Surface, *Dst, CloseIO)
    EndProcedure

    Procedure.b LockSurface(*Surface)
        ProcedureReturn pLockSurface(*Surface)
    EndProcedure

    Procedure UnlockSurface(*Surface)
        pUnlockSurface(*Surface)
    EndProcedure

    Procedure.b MustLockSurface(*Surface.SDL_Surface)
        ; SDL_MustLockSurface is a C macro: (flags & LOCK_NEEDED) == LOCK_NEEDED.
        ; Implemented inline here, no SDL call needed.
        If *Surface = 0
            ProcedureReturn #False
        EndIf
        If (*Surface\flags & #SDL_SURFACE_LOCK_NEEDED) = #SDL_SURFACE_LOCK_NEEDED
            ProcedureReturn #True
        EndIf
        ProcedureReturn #False
    EndProcedure

    Procedure.b ReadSurfacePixel(*Surface, X.l, Y.l, *OutR, *OutG, *OutB, *OutA)
        ProcedureReturn pReadSurfacePixel(*Surface, X, Y, *OutR, *OutG, *OutB, *OutA)
    EndProcedure

    Procedure.b WriteSurfacePixel(*Surface, X.l, Y.l, R.a, G.a, B.a, A.a)
        ProcedureReturn pWriteSurfacePixel(*Surface, X, Y, R, G, B, A)
    EndProcedure

    Procedure.b BlitSurface(*Src, *SrcRect.SDL_Rect, *Dst, *DstRect.SDL_Rect)
        ProcedureReturn pBlitSurface(*Src, *SrcRect, *Dst, *DstRect)
    EndProcedure

    Procedure.b BlitSurfaceScaled(*Src, *SrcRect.SDL_Rect, *Dst, *DstRect.SDL_Rect, ScaleMode.l)
        ProcedureReturn pBlitSurfaceScaled(*Src, *SrcRect, *Dst, *DstRect, ScaleMode)
    EndProcedure

    Procedure.b StretchSurface(*Src, *SrcRect.SDL_Rect, *Dst, *DstRect.SDL_Rect, ScaleMode.l)
        ProcedureReturn pStretchSurface(*Src, *SrcRect, *Dst, *DstRect, ScaleMode)
    EndProcedure

    Procedure.b FillSurfaceRects(*Surface, *Rects.SDL_Rect, Count.l, MappedColor.l)
        ProcedureReturn pFillSurfaceRects(*Surface, *Rects, Count, MappedColor)
    EndProcedure

    Procedure.b ClearSurface(*Surface, R.f, G.f, B.f, A.f)
        ProcedureReturn pClearSurface(*Surface, R, G, B, A)
    EndProcedure

    Procedure.b FlipSurface(*Surface, Flip.l)
        ProcedureReturn pFlipSurface(*Surface, Flip)
    EndProcedure

    Procedure.i ConvertSurface(*Surface, Format.l)
        ProcedureReturn pConvertSurface(*Surface, Format)
    EndProcedure

    Procedure.i ScaleSurface(*Surface, W.l, H.l, ScaleMode.l)
        ProcedureReturn pScaleSurface(*Surface, W, H, ScaleMode)
    EndProcedure

    Procedure.b SetSurfaceColorKey(*Surface, Enabled.b, MappedColor.l)
        ProcedureReturn pSetSurfaceColorKey(*Surface, Enabled, MappedColor)
    EndProcedure

    Procedure.b GetSurfaceColorKey(*Surface, *OutColor)
        ProcedureReturn pGetSurfaceColorKey(*Surface, *OutColor)
    EndProcedure

    Procedure.b SurfaceHasColorKey(*Surface)
        ProcedureReturn pSurfaceHasColorKey(*Surface)
    EndProcedure

    Procedure.b SetSurfaceColorMod(*Surface, R.a, G.a, B.a)
        ProcedureReturn pSetSurfaceColorMod(*Surface, R, G, B)
    EndProcedure

    Procedure.b GetSurfaceColorMod(*Surface, *OutR, *OutG, *OutB)
        ProcedureReturn pGetSurfaceColorMod(*Surface, *OutR, *OutG, *OutB)
    EndProcedure

    Procedure.b SetSurfaceAlphaMod(*Surface, Alpha.a)
        ProcedureReturn pSetSurfaceAlphaMod(*Surface, Alpha)
    EndProcedure

    Procedure.b GetSurfaceAlphaMod(*Surface, *OutAlpha)
        ProcedureReturn pGetSurfaceAlphaMod(*Surface, *OutAlpha)
    EndProcedure

    Procedure.b SetSurfaceBlendMode(*Surface, BlendMode.l)
        ProcedureReturn pSetSurfaceBlendMode(*Surface, BlendMode)
    EndProcedure

    Procedure.b GetSurfaceBlendMode(*Surface, *OutBlendMode)
        ProcedureReturn pGetSurfaceBlendMode(*Surface, *OutBlendMode)
    EndProcedure
    ;}


    ;{ Public - Filesystem (SDL_filesystem.h - path helpers)
    Procedure.s GetBasePath()
        ; SDL caches the result internally; do NOT free.
        Protected *Cstr = pGetBasePath()
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.s GetPrefPath(Org.s, App.s)
        ; SDL allocates the result; we copy to a PB string and free.
        Protected *Cstr = pGetPrefPath(Org, App)
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        Protected Result.s = PeekS(*Cstr, -1, #PB_UTF8)
        pFreeMem(*Cstr)
        ProcedureReturn Result
    EndProcedure

    Procedure.s GetCWD()
        Protected *Cstr = pGetCurrentDirectory()
        If *Cstr = 0
            ProcedureReturn ""
        EndIf
        Protected Result.s = PeekS(*Cstr, -1, #PB_UTF8)
        pFreeMem(*Cstr)
        ProcedureReturn Result
    EndProcedure

    Procedure.b GetPathInfo(Path.s, *OutInfo.SDL_PathInfo)
        ProcedureReturn pGetPathInfo(Path, *OutInfo)
    EndProcedure

    Procedure.b EnumerateDirectory(Path.s, *Callback, *UserData)
        ProcedureReturn pEnumerateDirectory(Path, *Callback, *UserData)
    EndProcedure
    ;}


    ;{ Public - Locale (SDL_locale.h)
    Procedure.i GetPreferredLocales(*OutCount)
        ; Returns SDL_Locale **; caller must FreeMem the outer pointer.
        ProcedureReturn pGetPreferredLocales(*OutCount)
    EndProcedure
    ;}


    ;{ Public - GPU (Phase 3A)
    Procedure.l GetNumGPUDrivers()
        ProcedureReturn pGetNumGPUDrivers()
    EndProcedure

    Procedure.s GetGPUDriver(Index.l)
        Protected *Cstr = pGetGPUDriver(Index)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.i CreateGPUDevice(FormatFlags.l, DebugMode.b, Name.s)
        If Len(Name) = 0
            ProcedureReturn pCreateGPUDevice(FormatFlags, DebugMode, 0)
        EndIf
        Protected ByteCount.l = StringByteLength(Name, #PB_UTF8) + 1
        Protected *Buf = AllocateMemory(ByteCount)
        PokeS(*Buf, Name, ByteCount, #PB_UTF8)
        Protected.i Result = pCreateGPUDevice(FormatFlags, DebugMode, *Buf)
        FreeMemory(*Buf)
        ProcedureReturn Result
    EndProcedure

    Procedure.i CreateGPUDeviceWithProperties(Props.l)
        ProcedureReturn pCreateGPUDeviceWithProperties(Props)
    EndProcedure

    Procedure DestroyGPUDevice(*Device)
        pDestroyGPUDevice(*Device)
    EndProcedure

    Procedure.s GetGPUDeviceDriver(*Device)
        Protected *Cstr = pGetGPUDeviceDriver(*Device)
        If *Cstr = 0 : ProcedureReturn "" : EndIf
        ProcedureReturn PeekS(*Cstr, -1, #PB_UTF8)
    EndProcedure

    Procedure.l GetGPUDeviceProperties(*Device)
        ProcedureReturn pGetGPUDeviceProperties(*Device)
    EndProcedure

    Procedure.l GetGPUShaderFormats(*Device)
        ProcedureReturn pGetGPUShaderFormats(*Device)
    EndProcedure

    Procedure.b ClaimWindowForGPUDevice(*Device, *Window)
        ProcedureReturn pClaimWindowForGPUDevice(*Device, *Window)
    EndProcedure

    Procedure ReleaseWindowFromGPUDevice(*Device, *Window)
        pReleaseWindowFromGPUDevice(*Device, *Window)
    EndProcedure

    Procedure.b WindowSupportsGPUPresentMode(*Device, *Window, PresentMode.l)
        ProcedureReturn pWindowSupportsGPUPresentMode(*Device, *Window, PresentMode)
    EndProcedure

    Procedure.b WindowSupportsGPUSwapchainComposition(*Device, *Window, Composition.l)
        ProcedureReturn pWindowSupportsGPUSwapchainComposition(*Device, *Window, Composition)
    EndProcedure

    Procedure.l GetGPUSwapchainTextureFormat(*Device, *Window)
        ProcedureReturn pGetGPUSwapchainTextureFormat(*Device, *Window)
    EndProcedure

    Procedure.b SetGPUSwapchainParameters(*Device, *Window, Composition.l, PresentMode.l)
        ProcedureReturn pSetGPUSwapchainParameters(*Device, *Window, Composition, PresentMode)
    EndProcedure

    Procedure.b SetGPUAllowedFramesInFlight(*Device, AllowedFramesInFlight.l)
        ProcedureReturn pSetGPUAllowedFramesInFlight(*Device, AllowedFramesInFlight)
    EndProcedure

    Procedure.b WaitForGPUSwapchain(*Device, *Window)
        ProcedureReturn pWaitForGPUSwapchain(*Device, *Window)
    EndProcedure

    Procedure.i AcquireGPUCommandBuffer(*Device)
        ProcedureReturn pAcquireGPUCommandBuffer(*Device)
    EndProcedure

    Procedure.b AcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
        ProcedureReturn pAcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
    EndProcedure

    Procedure.b WaitAndAcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
        ProcedureReturn pWaitAndAcquireGPUSwapchainTexture(*CommandBuffer, *Window, *OutTexturePtr, *OutWidth, *OutHeight)
    EndProcedure

    Procedure.b SubmitGPUCommandBuffer(*CommandBuffer)
        ProcedureReturn pSubmitGPUCommandBuffer(*CommandBuffer)
    EndProcedure

    Procedure.i SubmitGPUCommandBufferAndAcquireFence(*CommandBuffer)
        ProcedureReturn pSubmitGPUCommandBufferAndAcquireFence(*CommandBuffer)
    EndProcedure

    Procedure.b CancelGPUCommandBuffer(*CommandBuffer)
        ProcedureReturn pCancelGPUCommandBuffer(*CommandBuffer)
    EndProcedure

    Procedure.i BeginGPURenderPass(*CommandBuffer, *ColorTargets.SDL_GPUColorTargetInfo, NumColorTargets.l, *DepthStencilTarget.SDL_GPUDepthStencilTargetInfo)
        ProcedureReturn pBeginGPURenderPass(*CommandBuffer, *ColorTargets, NumColorTargets, *DepthStencilTarget)
    EndProcedure

    Procedure EndGPURenderPass(*RenderPass)
        pEndGPURenderPass(*RenderPass)
    EndProcedure

    Procedure SetGPUViewport(*RenderPass, *Viewport.SDL_GPUViewport)
        pSetGPUViewport(*RenderPass, *Viewport)
    EndProcedure

    Procedure SetGPUScissor(*RenderPass, *Scissor.SDL_Rect)
        pSetGPUScissor(*RenderPass, *Scissor)
    EndProcedure

    Procedure.b WaitForGPUFences(*Device, WaitAll.b, *Fences, NumFences.l)
        ProcedureReturn pWaitForGPUFences(*Device, WaitAll, *Fences, NumFences)
    EndProcedure

    Procedure.b QueryGPUFence(*Device, *Fence)
        ProcedureReturn pQueryGPUFence(*Device, *Fence)
    EndProcedure

    Procedure ReleaseGPUFence(*Device, *Fence)
        pReleaseGPUFence(*Device, *Fence)
    EndProcedure

    Procedure.b WaitForGPUIdle(*Device)
        ProcedureReturn pWaitForGPUIdle(*Device)
    EndProcedure

    Procedure.l GetGPUTextureFormatFromPixelFormat(PixelFormat.l)
        ProcedureReturn pGetGPUTextureFormatFromPixelFormat(PixelFormat)
    EndProcedure

    Procedure.l GetPixelFormatFromGPUTextureFormat(TextureFormat.l)
        ProcedureReturn pGetPixelFormatFromGPUTextureFormat(TextureFormat)
    EndProcedure
    ;}


    ;{ Public - GPU (Phase 3B)
    Procedure.i CreateGPUShader(*Device, *CreateInfo.SDL_GPUShaderCreateInfo)
        ProcedureReturn pCreateGPUShader(*Device, *CreateInfo)
    EndProcedure

    Procedure ReleaseGPUShader(*Device, *Shader)
        pReleaseGPUShader(*Device, *Shader)
    EndProcedure

    Procedure.i CreateGPUGraphicsPipeline(*Device, *CreateInfo.SDL_GPUGraphicsPipelineCreateInfo)
        ProcedureReturn pCreateGPUGraphicsPipeline(*Device, *CreateInfo)
    EndProcedure

    Procedure ReleaseGPUGraphicsPipeline(*Device, *Pipeline)
        pReleaseGPUGraphicsPipeline(*Device, *Pipeline)
    EndProcedure

    Procedure.i CreateGPUBuffer(*Device, *CreateInfo.SDL_GPUBufferCreateInfo)
        ProcedureReturn pCreateGPUBuffer(*Device, *CreateInfo)
    EndProcedure

    Procedure ReleaseGPUBuffer(*Device, *Buffer)
        pReleaseGPUBuffer(*Device, *Buffer)
    EndProcedure

    Procedure SetGPUBufferName(*Device, *Buffer, Name.s)
        pSetGPUBufferName(*Device, *Buffer, Name)
    EndProcedure

    Procedure.i CreateGPUTransferBuffer(*Device, *CreateInfo.SDL_GPUTransferBufferCreateInfo)
        ProcedureReturn pCreateGPUTransferBuffer(*Device, *CreateInfo)
    EndProcedure

    Procedure ReleaseGPUTransferBuffer(*Device, *TransferBuffer)
        pReleaseGPUTransferBuffer(*Device, *TransferBuffer)
    EndProcedure

    Procedure.i MapGPUTransferBuffer(*Device, *TransferBuffer, Cycle.b)
        ProcedureReturn pMapGPUTransferBuffer(*Device, *TransferBuffer, Cycle)
    EndProcedure

    Procedure UnmapGPUTransferBuffer(*Device, *TransferBuffer)
        pUnmapGPUTransferBuffer(*Device, *TransferBuffer)
    EndProcedure

    Procedure.i BeginGPUCopyPass(*CommandBuffer)
        ProcedureReturn pBeginGPUCopyPass(*CommandBuffer)
    EndProcedure

    Procedure EndGPUCopyPass(*CopyPass)
        pEndGPUCopyPass(*CopyPass)
    EndProcedure

    Procedure UploadToGPUBuffer(*CopyPass, *Source.SDL_GPUTransferBufferLocation, *Destination.SDL_GPUBufferRegion, Cycle.b)
        pUploadToGPUBuffer(*CopyPass, *Source, *Destination, Cycle)
    EndProcedure

    Procedure BindGPUGraphicsPipeline(*RenderPass, *Pipeline)
        pBindGPUGraphicsPipeline(*RenderPass, *Pipeline)
    EndProcedure

    Procedure BindGPUVertexBuffers(*RenderPass, FirstSlot.l, *Bindings.SDL_GPUBufferBinding, NumBindings.l)
        pBindGPUVertexBuffers(*RenderPass, FirstSlot, *Bindings, NumBindings)
    EndProcedure

    Procedure DrawGPUPrimitives(*RenderPass, NumVertices.l, NumInstances.l, FirstVertex.l, FirstInstance.l)
        pDrawGPUPrimitives(*RenderPass, NumVertices, NumInstances, FirstVertex, FirstInstance)
    EndProcedure
    ;}


    ;{ Public - GPU (Phase 3C - textures + samplers + indexed draw)
    Procedure.i CreateGPUTexture(*Device, *CreateInfo.SDL_GPUTextureCreateInfo)
        ProcedureReturn pCreateGPUTexture(*Device, *CreateInfo)
    EndProcedure

    Procedure ReleaseGPUTexture(*Device, *Texture)
        pReleaseGPUTexture(*Device, *Texture)
    EndProcedure

    Procedure SetGPUTextureName(*Device, *Texture, Name.s)
        pSetGPUTextureName(*Device, *Texture, Name)
    EndProcedure

    Procedure.l CalculateGPUTextureFormatSize(Format.l, Width.l, Height.l, DepthOrLayerCount.l)
        ProcedureReturn pCalculateGPUTextureFormatSize(Format, Width, Height, DepthOrLayerCount)
    EndProcedure

    Procedure.i CreateGPUSampler(*Device, *CreateInfo.SDL_GPUSamplerCreateInfo)
        ProcedureReturn pCreateGPUSampler(*Device, *CreateInfo)
    EndProcedure

    Procedure ReleaseGPUSampler(*Device, *Sampler)
        pReleaseGPUSampler(*Device, *Sampler)
    EndProcedure

    Procedure UploadToGPUTexture(*CopyPass, *Source.SDL_GPUTextureTransferInfo, *Destination.SDL_GPUTextureRegion, Cycle.b)
        pUploadToGPUTexture(*CopyPass, *Source, *Destination, Cycle)
    EndProcedure

    Procedure DownloadFromGPUTexture(*CopyPass, *Source.SDL_GPUTextureRegion, *Destination.SDL_GPUTextureTransferInfo)
        pDownloadFromGPUTexture(*CopyPass, *Source, *Destination)
    EndProcedure

    Procedure BlitGPUTexture(*CommandBuffer, *Info.SDL_GPUBlitInfo)
        pBlitGPUTexture(*CommandBuffer, *Info)
    EndProcedure

    Procedure GenerateMipmapsForGPUTexture(*CommandBuffer, *Texture)
        pGenerateMipmapsForGPUTexture(*CommandBuffer, *Texture)
    EndProcedure

    Procedure BindGPUVertexSamplers(*RenderPass, FirstSlot.l, *Bindings.SDL_GPUTextureSamplerBinding, NumBindings.l)
        pBindGPUVertexSamplers(*RenderPass, FirstSlot, *Bindings, NumBindings)
    EndProcedure

    Procedure BindGPUFragmentSamplers(*RenderPass, FirstSlot.l, *Bindings.SDL_GPUTextureSamplerBinding, NumBindings.l)
        pBindGPUFragmentSamplers(*RenderPass, FirstSlot, *Bindings, NumBindings)
    EndProcedure

    Procedure BindGPUVertexStorageBuffers(*RenderPass, FirstSlot.l, *StorageBuffers, NumBindings.l)
        pBindGPUVertexStorageBuffers(*RenderPass, FirstSlot, *StorageBuffers, NumBindings)
    EndProcedure

    Procedure BindGPUFragmentStorageBuffers(*RenderPass, FirstSlot.l, *StorageBuffers, NumBindings.l)
        pBindGPUFragmentStorageBuffers(*RenderPass, FirstSlot, *StorageBuffers, NumBindings)
    EndProcedure

    Procedure BindGPUVertexStorageTextures(*RenderPass, FirstSlot.l, *StorageTextures, NumBindings.l)
        pBindGPUVertexStorageTextures(*RenderPass, FirstSlot, *StorageTextures, NumBindings)
    EndProcedure

    Procedure BindGPUFragmentStorageTextures(*RenderPass, FirstSlot.l, *StorageTextures, NumBindings.l)
        pBindGPUFragmentStorageTextures(*RenderPass, FirstSlot, *StorageTextures, NumBindings)
    EndProcedure

    Procedure BindGPUIndexBuffer(*RenderPass, *Binding.SDL_GPUBufferBinding, IndexElementSize.l)
        pBindGPUIndexBuffer(*RenderPass, *Binding, IndexElementSize)
    EndProcedure

    Procedure DrawGPUIndexedPrimitives(*RenderPass, NumIndices.l, NumInstances.l, FirstIndex.l, VertexOffset.l, FirstInstance.l)
        pDrawGPUIndexedPrimitives(*RenderPass, NumIndices, NumInstances, FirstIndex, VertexOffset, FirstInstance)
    EndProcedure
    ;}


    ;{ Public - GPU (Phase 3D - uniforms + compute)
    Procedure PushGPUVertexUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
        pPushGPUVertexUniformData(*CommandBuffer, SlotIndex, *Data, Size)
    EndProcedure

    Procedure PushGPUFragmentUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
        pPushGPUFragmentUniformData(*CommandBuffer, SlotIndex, *Data, Size)
    EndProcedure

    Procedure PushGPUComputeUniformData(*CommandBuffer, SlotIndex.l, *Data, Size.l)
        pPushGPUComputeUniformData(*CommandBuffer, SlotIndex, *Data, Size)
    EndProcedure

    Procedure.i CreateGPUComputePipeline(*Device, *CreateInfo.SDL_GPUComputePipelineCreateInfo)
        ProcedureReturn pCreateGPUComputePipeline(*Device, *CreateInfo)
    EndProcedure

    Procedure ReleaseGPUComputePipeline(*Device, *Pipeline)
        pReleaseGPUComputePipeline(*Device, *Pipeline)
    EndProcedure

    Procedure.i BeginGPUComputePass(*CommandBuffer, *StorageTextureBindings.SDL_GPUStorageTextureReadWriteBinding, NumTextureBindings.l, *StorageBufferBindings.SDL_GPUStorageBufferReadWriteBinding, NumBufferBindings.l)
        ProcedureReturn pBeginGPUComputePass(*CommandBuffer, *StorageTextureBindings, NumTextureBindings, *StorageBufferBindings, NumBufferBindings)
    EndProcedure

    Procedure EndGPUComputePass(*ComputePass)
        pEndGPUComputePass(*ComputePass)
    EndProcedure

    Procedure BindGPUComputePipeline(*ComputePass, *Pipeline)
        pBindGPUComputePipeline(*ComputePass, *Pipeline)
    EndProcedure

    Procedure DispatchGPUCompute(*ComputePass, GroupCountX.l, GroupCountY.l, GroupCountZ.l)
        pDispatchGPUCompute(*ComputePass, GroupCountX, GroupCountY, GroupCountZ)
    EndProcedure

    Procedure DispatchGPUComputeIndirect(*ComputePass, *Buffer, Offset.l)
        pDispatchGPUComputeIndirect(*ComputePass, *Buffer, Offset)
    EndProcedure

    Procedure BindGPUComputeStorageBuffers(*ComputePass, FirstSlot.l, *StorageBuffers, NumBindings.l)
        pBindGPUComputeStorageBuffers(*ComputePass, FirstSlot, *StorageBuffers, NumBindings)
    EndProcedure

    Procedure BindGPUComputeStorageTextures(*ComputePass, FirstSlot.l, *StorageTextures, NumBindings.l)
        pBindGPUComputeStorageTextures(*ComputePass, FirstSlot, *StorageTextures, NumBindings)
    EndProcedure

    ; --- Phase 3E ---
    Procedure.b GPUSupportsShaderFormats(FormatFlags.l, Name.s)
        ; Name may be NULL (no driver pin). Empty string -> NULL.
        If Name = ""
            ProcedureReturn pGPUSupportsShaderFormats(FormatFlags, 0)
        EndIf
        Protected *Buf = AllocateMemory(StringByteLength(Name, #PB_UTF8) + 1)
        If Not *Buf
            ProcedureReturn #False
        EndIf
        PokeS(*Buf, Name, -1, #PB_UTF8)
        Protected Result.b = pGPUSupportsShaderFormats(FormatFlags, *Buf)
        FreeMemory(*Buf)
        ProcedureReturn Result
    EndProcedure

    Procedure.b GPUSupportsProperties(Props.l)
        ProcedureReturn pGPUSupportsProperties(Props)
    EndProcedure

    Procedure.b GPUTextureSupportsFormat(*Device, Format.l, Type.l, Usage.l)
        ProcedureReturn pGPUTextureSupportsFormat(*Device, Format, Type, Usage)
    EndProcedure

    Procedure.b GPUTextureSupportsSampleCount(*Device, Format.l, SampleCount.l)
        ProcedureReturn pGPUTextureSupportsSampleCount(*Device, Format, SampleCount)
    EndProcedure

    Procedure.l GPUTextureFormatTexelBlockSize(Format.l)
        ProcedureReturn pGPUTextureFormatTexelBlockSize(Format)
    EndProcedure

    Procedure SetGPUStencilReference(*RenderPass, Reference.a)
        pSetGPUStencilReference(*RenderPass, Reference)
    EndProcedure

    Procedure SetGPUBlendConstants(*RenderPass, *BlendConstants.SDL_FColor)
        pSetGPUBlendConstants(*RenderPass, *BlendConstants)
    EndProcedure

    ; --- Phase 3F mop-up ---
    Procedure DownloadFromGPUBuffer(*CopyPass, *Source.SDL_GPUBufferRegion, *Destination.SDL_GPUTransferBufferLocation)
        pDownloadFromGPUBuffer(*CopyPass, *Source, *Destination)
    EndProcedure

    Procedure CopyGPUBufferToBuffer(*CopyPass, *Source.SDL_GPUBufferLocation, *Destination.SDL_GPUBufferLocation, Size.l, Cycle.b)
        pCopyGPUBufferToBuffer(*CopyPass, *Source, *Destination, Size, Cycle)
    EndProcedure

    Procedure CopyGPUTextureToTexture(*CopyPass, *Source.SDL_GPUTextureLocation, *Destination.SDL_GPUTextureLocation, W.l, H.l, D.l, Cycle.b)
        pCopyGPUTextureToTexture(*CopyPass, *Source, *Destination, W, H, D, Cycle)
    EndProcedure

    Procedure DrawGPUPrimitivesIndirect(*RenderPass, *Buffer, Offset.l, DrawCount.l)
        pDrawGPUPrimitivesIndirect(*RenderPass, *Buffer, Offset, DrawCount)
    EndProcedure

    Procedure DrawGPUIndexedPrimitivesIndirect(*RenderPass, *Buffer, Offset.l, DrawCount.l)
        pDrawGPUIndexedPrimitivesIndirect(*RenderPass, *Buffer, Offset, DrawCount)
    EndProcedure

    Procedure BindGPUComputeSamplers(*ComputePass, FirstSlot.l, *Bindings.SDL_GPUTextureSamplerBinding, NumBindings.l)
        pBindGPUComputeSamplers(*ComputePass, FirstSlot, *Bindings, NumBindings)
    EndProcedure

    Procedure PushGPUDebugGroup(*CommandBuffer, Name.s)
        pPushGPUDebugGroup(*CommandBuffer, Name)
    EndProcedure

    Procedure PopGPUDebugGroup(*CommandBuffer)
        pPopGPUDebugGroup(*CommandBuffer)
    EndProcedure

    Procedure InsertGPUDebugLabel(*CommandBuffer, Text.s)
        pInsertGPUDebugLabel(*CommandBuffer, Text)
    EndProcedure
    ;}
EndModule
