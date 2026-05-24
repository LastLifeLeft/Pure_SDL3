# Wrapped categories — quick map

Indexed by SDL header file. For each: status, what's covered, what's intentionally not, and where the user-facing names live in the wrapper.

# Fully wrapped (high-confidence "just call it")

## SDL_init.h, SDL_main_impl.h
- `Init`, `InitSubSystem`, `Quit`, `QuitSubSystem`, `WasInit`, `RunOnMainThread`
- `SDL_INIT_*` flags (constants)

## SDL_error.h
- `GetError`, `SetError`, `ClearError`, `OutOfMemory`
- Wrapper uses raw pointer for variadic setError to avoid `.p-utf8` pitfalls

## SDL_hints.h
- `SetHint`, `SetHintWithPriority`, `ResetHint`, `ResetHints`, `GetHint`, `GetHintBoolean`
- All ~267 `SDL_HINT_*` string constants

## SDL_properties.h
- Full properties API: Create/Destroy, Set/Get of every typed flavour (string/number/float/bool/pointer), Has, Type, Clear, Lock, Enumerate
- Built-in property keys for window, renderer, GPU device, GPU texture, etc.

## SDL_log.h
- `SetLogPriorities`, `SetLogPriority`, `GetLogPriority`, `LogApp` (renamed from `SDL_Log`), `LogTrace`/`LogVerbose`/`LogDebug`/`LogInfo`/`LogWarn`/`LogError`/`LogCritical`, `LogMessage` (varargs handled by hardcoding `"%s"` and concatenating in PB)

## SDL_assert.h
- `ReportAssertion` (raw-pointer params for lifetime safety), `SetAssertionHandler`, `GetDefaultAssertionHandler`, `GetAssertionReport`, `ResetAssertionReport`
- `SDL_AssertState` enum

## SDL_version.h, SDL_revision.h
- `GetVersion`, `GetRevision`, `VERSION_NUM_MAJOR/MINOR/MICRO`, `VERSIONNUM`

## SDL_keyboard.h, SDL_scancode.h, SDL_keycode.h
- Full keyboard state: `GetKeyboardFocus`, `GetKeyboardState`, `ResetKeyboard`, `GetModState`, `SetModState`, `GetKeyFromScancode`, `GetScancodeFromKey`, `GetScancodeName`, `GetKeyName`, `GetScancodeFromName`, `GetKeyFromName`
- Text input: `StartTextInput`, `StartTextInputWithProperties`, `StopTextInput`, `ClearComposition`, `SetTextInputArea`, `GetTextInputArea`, `TextInputActive`, `HasScreenKeyboardSupport`, `ScreenKeyboardShown`
- Multi-device: `HasKeyboard`, `GetKeyboards`, `GetKeyboardNameForID`
- Full `SDL_Scancode`, `SDL_Keycode`, `SDL_Keymod` constant sets

## SDL_mouse.h
- All button/wheel/motion/relative/cursor/system-cursor APIs
- Animated cursor support: `CreateAnimatedCursor`

## SDL_joystick.h
- Full joystick API including virtual joystick attach with descriptor struct, all hat/axis/button/trackball, sensor support, LED/rumble/trigger-rumble

## SDL_gamepad.h
- Full gamepad layer over joystick: open/close, button/axis state, button labels, type/face style, accel/gyro sensors, touchpad data, mapping load/save, GUID match

## SDL_touch.h
- `GetTouchDevices`, `GetTouchDeviceName`, `GetTouchDeviceType`, `GetTouchFingers`

## SDL_pen.h
- `GetPenDeviceType`

## SDL_sensor.h
- All sensor enumeration + open/close + data + property reads

## SDL_events.h
- `PollEvent`, `WaitEvent`, `WaitEventTimeout`, `PushEvent`, `PumpEvents`, `PeepEvents`, `HasEvent`, `HasEvents`, `FlushEvent`, `FlushEvents`, `RegisterEvents`
- Event filter callbacks: `SetEventFilter`, `GetEventFilter`, `AddEventWatch`, `DelEventWatch`, `FilterEvents`, `EventEnabled`, `SetEventEnabled`
- Full `SDL_Event` union with every event subtype struct
- All event-type constants

## SDL_video.h
- All window create/destroy variants (incl. with properties + popups)
- Window state: show/hide/raise/min/max/restore/borderless/resizable/fullscreen/modal
- Position/size/title/icon/shape/opacity/mouse-rect/aspect-ratio
- Display enumeration: `GetDisplays`, `GetPrimaryDisplay`, `GetDisplayBounds`, `GetDisplayUsableBounds`, `GetDisplayContentScale`, `GetDisplayName`, `GetDisplayForWindow`, `GetDisplayForPoint`, `GetDisplayForRect`, display orientation
- Display modes: `GetCurrentDisplayMode`, `GetDesktopDisplayMode`, `GetFullscreenDisplayModes`, `GetClosestFullscreenDisplayMode`
- Direct window surface (no Renderer): `GetWindowSurface`, `UpdateWindowSurface`, `UpdateWindowSurfaceRects`, `DestroyWindowSurface`
- Flash, parent/modal, shape, sync state, screen keyboard, mouse grab
- Position-special constants (`SDL_WINDOWPOS_UNDEFINED`, `SDL_WINDOWPOS_CENTERED`)
- All `SDL_WINDOW_*` flags

## SDL_render.h (2D renderer)
- Lifecycle, drivers, vsync, present, clear, draw color, blend mode, scale, viewport, clip rect
- Logical presentation
- Primitives: points, lines, rects (with fill variants), geometry (vertex array)
- Texture API: `CreateTexture`, `CreateTextureFromSurface`, `CreateTextureWithProperties`, `DestroyTexture`, `Update*`, `Lock*`, `Unlock*`, `GetTextureSize`, `Set/GetTextureColorMod`, `Set/GetTextureAlphaMod`, `Set/GetTextureBlendMode`, `Set/GetTextureScaleMode`, `Set/GetRenderTarget`, `GetCurrentRenderOutputSize`
- Blit variants: `RenderTexture`, `RenderTextureRotated`, `RenderTextureTiled`, `RenderTextureAffine`, `RenderTexture9Grid`

## SDL_gpu.h (3D renderer / compute)
- **Status: 94/94 (only 2 Xbox-only GDK functions skipped).**
- See `SKILL.md` for the full feature list.
- Categories: device + swapchain, command buffer + fence, render pass + viewport/scissor, shaders, graphics pipeline (incl. depth-stencil + stencil ref + blend constants), vertex/index/transfer buffers, textures + samplers + sampler bindings, indexed + indirect draws, uniforms (vertex/fragment/compute), compute pipeline + dispatch + compute storage bindings + compute samplers, copy pass (upload/download/copy-buffer/copy-texture), texture upload/download, blit, mipmap generation, debug labels
- Complete `SDL_GPUTextureFormat` enum (105 entries)
- All format/usage/state/compare/stencil/blend/load/store/sample enums and bitfields
- Capability queries: `GPUSupportsShaderFormats`, `GPUSupportsProperties`, `GPUTextureSupportsFormat`, `GPUTextureSupportsSampleCount`, `GPUTextureFormatTexelBlockSize`

## SDL_audio.h
- Drivers + devices (playback + recording enumeration + names)
- Default device IDs constants
- Full `SDL_AudioFormat` enum (incl. native aliases)
- Stream lifecycle: high-level `OpenAudioDeviceStream`, low-level `OpenAudioDevice` + `CreateAudioStream` + `BindAudioStream`(s) / `UnbindAudioStream`(s) / `CloseAudioDevice`
- Stream state: format, frequency ratio, gain (per-stream and per-device), properties, queued bytes
- Data I/O: `PutAudioStreamData`, `Flush`, `Clear`, `Lock/UnlockAudioStream`, format-conversion `ConvertAudioSamples`, manual `MixAudio`, helper `GetSilenceValueForFormat`, `GetAudioFormatName`
- WAV: `LoadWAV` (from path), `LoadWAV_IO` (from any IOStream — embedded assets work)
- Channel maps: device + per-stream input/output (Get/Set)
- Callbacks: `SetAudioStreamGetCallback`, `SetAudioStreamPutCallback`, `SetAudioPostmixCallback`
- Device queries: `IsAudioDevicePhysical`, `IsAudioDevicePlayback`

## SDL_timer.h
- `GetTicks`, `GetTicksNS` — ms / ns since Init
- `GetPerformanceCounter`, `GetPerformanceFrequency` — raw high-res
- `DelayMs` (renamed from `Delay`), `DelayNS`, `DelayPrecise` (vsync-grade)
- `AddTimer`, `AddTimerNS`, `RemoveTimer` (callbacks need `--thread`)

## SDL_iostream.h
- Constructors: `IOFromFile`, `IOFromMem`, `IOFromConstMem`, `IOFromDynamicMem`, `OpenIO` (user-defined source via interface struct)
- Closing + introspection: `CloseIO`, `GetIOProperties`, `GetIOStatus`, `GetIOSize`, `SeekIO`, `TellIO`
- Raw read/write: `ReadIO`, `WriteIO`, `FlushIO`
- Whole-file convenience: `LoadFile`, `LoadFile_IO`, `SaveFile`, `SaveFile_IO`
- Typed read helpers (all 14): `ReadU8`/`ReadS8`, plus `ReadU16/S16/U32/S32/U64/S64` × LE/BE
- Typed write helpers (all 14): same matrix for writes
- Status + whence enum constants
- `SDL_IOStreamInterface` struct for custom sources

## SDL_surface.h
- Lifecycle: `CreateSurface`, `CreateSurfaceFrom`, `DestroySurface`, `DuplicateSurface`
- BMP: `LoadBMP` / `LoadBMP_IO`, `SaveBMP` / `SaveBMP_IO`
- Locking: `LockSurface`, `UnlockSurface`, `MustLockSurface` (PB-side macro)
- Pixels: `ReadSurfacePixel`, `WriteSurfacePixel`, `MapSurfaceRGB`, `MapSurfaceRGBA`
- Blits: `BlitSurface`, `BlitSurfaceScaled`, `StretchSurface`
- Fills: `FillSurfaceRect`, `FillSurfaceRects`, `ClearSurface`
- Transforms: `ConvertSurface`, `ScaleSurface`, `FlipSurface`
- Per-surface state: color key, color mod, alpha mod, blend mode
- `SDL_Surface` struct with correct C alignment

## SDL_filesystem.h (selective)
- `GetBasePath` — exe directory
- `GetPrefPath` — user data dir (platform-correct)
- `GetCWD` (renamed from `GetCurrentDirectory`) — process working directory
- `GetPathInfo` — file type + size + timestamps via `SDL_PathInfo`
- `EnumerateDirectory` — callback-based listing
- (Not wrapped: `CreateDirectory`, `RemovePath`, `RenamePath`, `CopyFile` — use PB built-ins)

## SDL_locale.h
- `GetPreferredLocales` — system language preference, returns `SDL_Locale **`

# Intentionally not wrapped (use PB built-ins)

These categories exist in SDL3 but offer no material advantage over PureBasic's built-in libraries on Windows. Do not propose wrapping unless the user explicitly asks.

| SDL category | Reason |
|---|---|
| `SDL_thread`, `SDL_mutex`, `SDL_atomic`, `SDL_semaphore` | PB's `CreateThread`, `CreateMutex`, etc. cover this on Windows |
| `SDL_filesystem` create/remove/rename/copy | PB's `CreateDirectory`, `DeleteFile`, etc. work fine |
| `SDL_clipboard` | PB's `GetClipboardText`, `SetClipboardText` etc. are sufficient on Windows |
| `SDL_messagebox` | PB's `MessageRequester` is sufficient |
| `SDL_dialog` (open/save file picker) | PB's `OpenFileRequester` works; the SDL version's only edge is being async, which the user hasn't needed |
| `SDL_haptic` | Niche, not requested |
| `SDL_camera` | Niche, not requested |
| `SDL_process` | Niche, not requested |
| `SDL_main`, `SDL_loadso` | Not needed: PB handles entry point and we use `OpenLibrary` ourselves |
| `SDL_metal`, `SDL_vulkan` | User uses D3D12 backend; no need |
| 2 `SDL_GDK*` GPU functions | Xbox-only |

If a future need comes up (e.g., async file picker that doesn't block the render loop), the missing categories are well-bounded — each is one slice of work.
