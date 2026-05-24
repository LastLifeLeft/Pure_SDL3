---
name: pure-sdl3
description: PureBasic wrapper for SDL3 (Pure_SDL3). Trigger on any Pure_SDL3 mention, `SDL3::*` calls in PB code, edits in a directory containing `Modules/SDL3.pbi`, or requests to wrap more SDL3 functions in PureBasic. Grounds you in the wrapper's conventions (constants keep `SDL_` prefix, procedures drop it, PB reserved-name renames, Win64 ABI for struct args, SDL_gpu HLSL register spaces), the 5-layer recipe for adding a function, gotchas (`.p-utf8` lifetime, structs >8 bytes via hidden pointer, callbacks via `ProcedureC` + `--thread`), and 28 example demos covering window/renderer/GPU (textured quad, depth cube, stencil mask), audio (synth/WAV/chord/callbacks), timers, IOStream, surfaces, filesystem, locale. Pair with the `purebasic` skill — that grounds general PB syntax, this grounds Pure_SDL3 specifically. Use proactively whenever PureBasic and SDL3 come together.
---

# Pure_SDL3 — PureBasic wrapper for SDL3

A 1:1 PureBasic binding for `SDL3.dll` that the user authored. The wrapper lives in a single PB module file at `Modules/SDL3.pbi` (one PB module per file is a hard constraint — PB IDE autocomplete breaks if a module spans multiple files). The runtime requirement is **PureBasic 6.40 x64 on Windows** (32-bit is rejected at compile time).

## What's already wrapped

A lot. Roughly:

- **Basics**: Init, Quit, errors, hints, properties, logging, version, asserts, `SDL_free`.
- **Input**: keyboard (scancodes + keycodes + keymods), mouse, joystick, gamepad (full), touch, pen, sensor.
- **Events**: full event union with all per-type structures.
- **Video / Window**: create/destroy, sizing, fullscreen, displays, modes, properties.
- **Renderer (2D)**: hardware-accelerated 2D renderer + texture management + blit variants.
- **GPU (3D)**: **complete**, 94/94 functions (only the 2 Xbox-only `SDL_GDK*` ones intentionally skipped). Device + swapchain, render passes, graphics pipelines (incl. depth-stencil state + stencil reference + blend constants), shaders, vertex layouts, vertex/index/transfer buffers, textures, samplers, sampler bindings, indexed + indirect draws, compute pipelines, debug labels, copy passes (upload/download/copy-buffer/copy-texture), mipmap generation, blit. The complete `SDL_GPUTextureFormat` enum (105 entries).
- **Audio**: device + stream basics, WAV loading, format conversion, multi-stream mixing + gain + pitch (frequency ratio), callbacks (Get/Put/Postmix), channel maps, locking, recording-device enumeration.
- **Timer**: `GetTicks`, `GetTicksNS`, `GetPerformanceCounter`, `GetPerformanceFrequency`, `Delay`/`DelayNS`/`DelayPrecise`, `AddTimer`/`AddTimerNS`/`RemoveTimer`.
- **IOStream**: file/mem/const-mem/dynamic-mem streams, all 28 typed Read/Write LE+BE helpers, `LoadFile`/`SaveFile`, plus `LoadWAV_IO` and `LoadBMP_IO` bridges.
- **Surface**: CPU pixel buffer, `LoadBMP`/`SaveBMP`, blits (incl. scaled + stretched), color key, color/alpha mod, blend mode, lock/unlock, conversion/scale/flip, single-pixel read/write, `CreateTextureFromSurface` bridge to Renderer.
- **Filesystem (selective)**: `GetBasePath`, `GetPrefPath`, `GetCWD` (renamed from `GetCurrentDirectory`, see PB reserved names), `GetPathInfo`, `EnumerateDirectory`.
- **Locale**: `GetPreferredLocales`.

## What's intentionally NOT wrapped

The user prefers PureBasic's built-ins where they exist and are sufficient on Windows. Don't propose wrapping these unless the user asks:

- `SDL_thread`, `SDL_mutex`, `SDL_atomic`, `SDL_semaphore` — use PB's `CreateThread`, `CreateMutex`, etc.
- `SDL_filesystem` beyond the path helpers above — use PB's `CreateDirectory`, `DirectoryEntry()`, `FileSize()`, etc.
- `SDL_clipboard`, `SDL_messagebox`, `SDL_dialog` — use PB's `GetClipboardText`, `MessageRequester`, `OpenFileRequester`.
- `SDL_main`, `SDL_loadso`, `SDL_haptic`, `SDL_camera`, `SDL_process`, `SDL_metal`, `SDL_vulkan` — out of scope.
- The two Xbox `SDL_GDK*` GPU functions.

## How to find things

- **The wrapper itself**: `Modules/SDL3.pbi` in the project — also bundled at `references/SDL3.pbi` here. Big file (~8000 lines), but `Grep` for the SDL function name (without prefix) or the constant name (with prefix) is fast.
- **Conventions, gotchas, architecture**: `references/conventions.md`.
- **What's wrapped per category, with function counts**: `references/categories.md`.
- **Working examples for any pattern**: `references/examples/` — 28 PB demos numbered 01–28, each with a header comment explaining what it exercises. Read them when in doubt — they're the canonical "how do I…" reference.

# Three things to internalize before writing code

## 1. The 5-layer wrapper architecture (used for every SDL function)

The wrapper uses **runtime dynamic loading** via `OpenLibrary` + `GetFunction`, exposed through PB's `PrototypeC` (which provides cdecl/SDLCALL calling convention). Every wrapped SDL function appears in **exactly five places** in `SDL3.pbi`, and adding a new function means touching all five. The layers, in file order:

1. **Public `Declare` in `DeclareModule SDL3`** — what users see. The name drops the `SDL_` prefix.
2. **`PrototypeC Proto_X(...)` in `Module SDL3`** — the C signature for PB.
3. **`Global pX.Proto_X` in `Module SDL3`** — private function-pointer slot.
4. **`pX = GetFunction(Library, "SDL_X")` inside the `LoadLibrary` procedure**.
5. **`Procedure X(...)` in `Module SDL3`** — the public implementation that calls `pX(...)`.

Skipping any layer = link-time failure or runtime crash. The five layers are also where you place the function within the file: existing sections are grouped by SDL category (Basics, Keyboard, Video, GPU 3A/3B/3C/3D, Renderer, Audio, Timer, IOStream, Surface, Filesystem, Locale, etc.), and prototypes/globals/GetFunction/procedures are clustered together at the end of the module body in the same order as the declares.

To add a new function: read `references/conventions.md` "Adding a new function" for the full step-by-step walkthrough including PrototypeC type letters and an annotated example.

## 2. Naming conventions

- **Constants keep their `SDL_` prefix**: `SDL3::#SDL_INIT_VIDEO`, `SDL3::#SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM`. This is so the SDL wiki maps 1:1 — never strip the `SDL_` from a constant.
- **Procedures drop the `SDL_` prefix**: `SDL3::CreateWindow(...)`, `SDL3::GetTicksNS()`.
- **Structs keep their `SDL_` prefix**: `SDL3::SDL_Event`, `SDL3::SDL_GPUShaderCreateInfo`, `SDL3::SDL_AudioSpec`.
- **PB reserved-name collisions force renames**. PB reserves a number of identifiers as command names even inside a module. Existing renames in the wrapper:
  - `Log` → `LogApp` (PB Math library)
  - `Delay` → `DelayMs` (PB System library)
  - `HideWindow` → `WindowHide` (PB Window library)
  - `GetWindowTitle` → `WindowGetTitle`, `SetWindowTitle` → `WindowSetTitle`
  - `CreateTexture` → `TextureCreate` (PB Texture library)
  - `GetCurrentDirectory` → `GetCWD` (PB FileSystem library)
  - Struct field `mod` → `keymod` (in `SDL_KeyboardEvent`; `Mod` is a PB operator)
  - Common reserved names to watch out for when adding new functions: `Open`, `Read`, `Write`, `Close`, `Get*`/`Set*` on common categories — try the build, see if PB complains, then rename in just the public layers (the `Proto_X` and `pX` names don't collide because they're prefixed). Adopt a `<Category><Verb>` or `<Verb><Adjective>` shape.

## 3. The most-bitten gotchas

These bit us during development. If something's misbehaving, check these first:

- **`.p-utf8` is killed when the call returns.** The temporary buffer PB allocates for a `Name.p-utf8` parameter is freed as soon as the wrapper returns. So:
  - **Never use `.p-utf8` if SDL *retains* the pointer** (e.g., `SDL_ReportAssertion`, `entrypoint` strings in `SDL_GPUShaderCreateInfo`). Use a raw `*Pointer` parameter and have the caller manage lifetime with `AllocateMemory` / `PokeS`.
  - **Never use `.p-utf8` when NULL has a special meaning.** `""` becomes a 1-byte empty C-string, not NULL. The wrapper takes a raw `*Pointer` and the public procedure handles the empty-string → 0 translation (see `CreateRenderer`, `CreateGPUDevice`).
- **Win64 ABI passes structs > 8 bytes by hidden pointer.** When a C function takes a struct *by value* and that struct is >8 bytes (e.g., `SDL_FColor` in `SDL_SetGPUBlendConstants`), the caller copies it onto its stack and passes the address. PB doesn't know to do this automatically — declare the PrototypeC parameter as `*Pointer` and let the wrapper take `*FColor.SDL_FColor` and pass it through.
- **Enum value subsetting causes silent format corruption.** If a wrapped enum is missing entries, later values are wrong. We had `SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM = 16` instead of `4` because earlier entries were omitted — the texture loaded as `BC4_R_UNORM` (single-channel compressed) and only red came out. Always wrap the FULL enum, not a "common subset". See `references/conventions.md` "Enum integrity".
- **C struct layout uses `Align #PB_Structure_AlignC`.** Already on every struct, but verify field sizes match exactly. Especially watch trailing padding before pointer fields on x64 — PB inserts it automatically when the directive is present.
- **Callbacks run on SDL's threads — and the program must be `--thread`.** Any code using `AddTimer`, audio `Get/Put/Postmix` callbacks, or other SDL callbacks **must** be compiled with `--thread` (compiler flag). User-supplied callbacks must be declared as `ProcedureC` (cdecl). Shared state goes in module-level globals — single 8-byte writes are atomic on x64.
- **SDL_gpu HLSL register space convention (D3D12 backend).** This isn't a PB-side gotcha but loses people who write shaders for SDL_gpu:
  - Vertex shader uniforms: `register(b0, space1)`
  - Pixel shader textures + samplers: `register(t0, space2)` + `register(s0, space2)`
  - Pixel shader uniforms: `register(b0, space3)`
  - Vertex inputs use `TEXCOORD<n>` semantics where `n` matches the SDL `location` (so input 0 = `TEXCOORD0`, input 1 = `TEXCOORD1`). VS output to PS input names must agree at register positions, and **including `SV_POSITION` as a PS input is required** even if unused.
- **Memory ownership is per-function.** SDL allocates a lot of arrays/strings the caller has to free. The wrapper exposes `SDL3::FreeMem(*p)` (an alias for `SDL_free`) — use it for anything SDL allocates. PB-allocated memory (via `AllocateMemory`) uses `FreeMemory`. Don't cross the streams. The function comments in `Modules/SDL3.pbi` mark which pattern applies. Specifically: returned strings from `GetAudioDeviceName`, `GetAudioFormatName`, `GetBasePath`, `GetGPUDeviceDriver`, etc. are **SDL-owned** (do not free). Strings from `GetPrefPath`, `GetCWD` are caller-allocated — but the wrapper already frees them internally and returns a PB string. Arrays from `GetKeyboards`, `GetMice`, `GetJoysticks`, `GetGamepads`, `GetAudioPlaybackDevices`, `GetAudioRecordingDevices`, `GetPreferredLocales` must be freed by the caller with `SDL3::FreeMem`.

# How to write a Pure_SDL3 program

A minimum-viable program structure:

```purebasic
IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    MessageRequester("Pure_SDL3", "Failed to load SDL3.dll") : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_VIDEO)
    MessageRequester("Pure_SDL3", "SDL_Init failed: " + SDL3::GetError()) : End
EndIf

; ... do work here ...

SDL3::Quit()
SDL3::UnloadLibrary()
```

For console-style demos use `OpenConsole()` + `PrintN` + `CloseConsole` and compile with `--console`. For demos with callbacks (`AddTimer`, audio Get/Put), add `--thread` to the compile command.

Example compile invocation (the user uses this on Windows):

```
"C:\Program Files\PureBasic\Compilers\pbcompiler.exe" example.pb --output example.exe --console --thread
```

Beware of running `pbcompiler` from Git Bash without the `--`-form options — `/OUTPUT` gets mangled into a path. Always use the long forms (`--output`, `--console`, `--thread`).

# Standard demo skeleton for a GPU/Renderer/Audio program

Most demos follow the same shape. Cribbed from `references/examples/01_Basics.pb` and the GPU/Audio demos:

```purebasic
EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

; ---- shaders / data ----
IncludePath #PB_Compiler_FilePath
DataSection
    ShaderStart: : IncludeBinary "MyDemo/shader.dxil" : ShaderEnd:
EndDataSection

; ---- Init ----
SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
SDL3::Init(SDL3::#SDL_INIT_VIDEO)

; ---- Resources ----
Define *Win = SDL3::CreateWindow(...)
; ...

; ---- Loop ----
Define Event.SDL3::SDL_Event
Define Running.b = #True
While Running
    While SDL3::PollEvent(@Event)
        Select Event\type
            Case SDL3::#SDL_EVENT_QUIT : Running = #False
            Case SDL3::#SDL_EVENT_KEY_DOWN
                If Event\key\scancode = SDL3::#SDL_SCANCODE_ESCAPE : Running = #False : EndIf
        EndSelect
    Wend
    ; ...frame...
Wend

; ---- Cleanup ----
SDL3::WaitForGPUIdle(*Dev)         ; if using GPU
SDL3::ReleaseGPU*(...)             ; one per GPU object, in reverse-creation order
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
```

# Example index — read these when in doubt

The 28 demos are in `references/examples/`. Read them — they're the canonical patterns:

| # | File | What it shows |
|---|---|---|
| 01 | `01_Version.pb` | LoadLibrary + GetVersion + GetRevision + Error API end-to-end |
| 02 | `02_InitQuit.pb` | Init/Quit/WasInit/AppMetadata + `RunOnMainThread` |
| 03 | `03_Hints.pb` | SetHint/GetHint/priority, listing the 267 hint constants |
| 04 | `04_Log.pb` | Logging (note `LogApp` not `Log`), categories, priorities |
| 05 | `05_Properties.pb` | Property bag API: create, set typed values, enumerate |
| 06 | `06_Assert.pb` | Assertion reporting (raw-pointer params to dodge `.p-utf8` lifetime) |
| 07 | `07_Events.pb` | PollEvent loop with the full event union |
| 08 | `08_EventLayout.pb` | Per-event-type struct field validation |
| 09 | `09_ScancodeKeycode.pb` | Scancode ↔ keycode mapping + Keymod flags |
| 10 | `10_KeyboardMouse.pb` | Keyboard state array + mouse state, relative mode, cursors |
| 11 | `11_Joystick.pb` | Joystick enumeration + buttons/axes/hats + rumble |
| 12 | `12_Gamepad.pb` | Gamepad layer: face buttons, axes, mapping |
| 13 | `13_TouchPenSensor.pb` | Touch/pen/sensor enumeration |
| 14 | `14_Window.pb` | **First interactive demo** — window + surface painting + Window events |
| 15 | `15_Renderer.pb` | Hardware-accelerated 2D renderer: vsync, alpha blend, rotating texture |
| 16 | `16_GPU.pb` | GPU Phase 3A: minimum-viable pipeline — device, swapchain, clear+present |
| 17 | `17_Triangle.pb` | GPU Phase 3B: animated rainbow triangle with uniforms + HLSL shaders |
| 18 | `18_TexturedQuad.pb` | Phase 3C: textured rotating quad + sampler (shaders in `18_TexturedQuad/`) |
| 19 | `19_DepthCube.pb` | Phase 3E: depth-tested rotating RGB cube (D24S8 attachment) |
| 20 | `20_StencilMask.pb` | Phase 3F: stencil-masked star reveal (3 pipelines: bg, mask, fg) |
| 21 | `21_SineTone.pb` | Audio A: pure synthesised 440 Hz tone via `OpenAudioDeviceStream` |
| 22 | `22_LoadWAV.pb` | Audio B: `LoadWAV` + `ConvertAudioSamples` + play |
| 23 | `23_ChordSynth.pb` | Audio C: 3-voice chord, `BindAudioStreams`, per-voice gain + pitch slide |
| 24 | `24_CallbackSiren.pb` | Audio D: `SetAudioStreamGetCallback`-driven LFO siren (`--thread`) |
| 25 | `25_Timer.pb` | High-res clocks + 60 FPS frame pacing with `DelayPrecise` + `AddTimer` (`--thread`) |
| 26 | `26_IOStream.pb` | `IncludeBinary` WAV → `IOFromConstMem` + `LoadWAV_IO`; typed Read/Write round-trip via `IOFromDynamicMem` |
| 27 | `27_Surface.pb` | Procedural sprite + color key + multi-blit + `SaveBMP` + `CreateTextureFromSurface` bridge |
| 28 | `28_EnvInfo.pb` | `GetBasePath` / `GetCWD` / `GetPrefPath` / `GetPathInfo` / `EnumerateDirectory` / `GetPreferredLocales` |

When the user asks about a domain you're unfamiliar with in this wrapper, **read the matching demo first** before guessing. The patterns are consistent across demos.

# DXC + HLSL workflow for SDL_gpu shaders

The user has DXC at `D:\Tools\DXC\bin\x64\dxc.exe`. Shader build commands live in `compile.bat` next to each example with shaders (18, 19, 20):

```bat
"D:\Tools\DXC\bin\x64\dxc.exe" -T vs_6_0 -E main -Fo my.vert.dxil my.vert.hlsl
"D:\Tools\DXC\bin\x64\dxc.exe" -T ps_6_0 -E main -Fo my.frag.dxil my.frag.hlsl
```

The compiled `.dxil` is embedded into the PB exe via `IncludeBinary`. Compile from MSYS2 bash works directly (just call `dxc.exe` with the right args); calling `compile.bat` via Git Bash often fails on `cmd //c` quoting issues — call DXC directly instead.

# When the user asks to wrap a new SDL function

1. **Fetch the exact C prototype**. Don't guess. `WebFetch` `https://raw.githubusercontent.com/libsdl-org/SDL/main/include/SDL3/SDL_<category>.h` for the signature. Also fetch the wiki page for any "do I free this?" / "is this NULL on failure?" notes.
2. **Find the right section** in `Modules/SDL3.pbi` (Grep for an existing function in the same category).
3. **Touch all 5 layers in order**: Declare, PrototypeC, Global pX, GetFunction, Procedure. Match the indentation + style of neighbors.
4. **Check for PB reserved-name collision** — try `pbcompiler --check` after each addition; PB will error out if the name is reserved. Rename only the public-facing `Declare` and `Procedure` if so.
5. **Handle ownership carefully** — if SDL allocates a result, document it in the public Declare line comment ("FreeMem when done") so callers know.
6. **If the function takes a struct by value > 8 bytes**, the prototype must take `*Pointer` and the wrapper procedure takes `*Struct.SDL_X` and passes the pointer. (Win64 ABI hidden-pointer rule.)
7. **If the function involves a callback**, document the C signature in a comment above the Declare so callers know what `ProcedureC` shape to write.
8. **Test by recompiling an existing example** with `--check` to catch syntax/link errors immediately, then write a tiny demo that exercises the new function.

A full walkthrough with annotated diff lives in `references/conventions.md`.

# Style notes that match the user's preferences

- The user is fluent in PureBasic ("I'll always code faster with the PB functions I've been using for decades"). Don't over-explain PB; explain SDL or Win64 specifics where they matter.
- The user keeps comments terse and to the point. Match that. Multi-line block comments at the top of demos describe what the demo proves, in 5–15 lines.
- The user prefers tight, working iterations to long planning documents.
- The user prefers PB built-ins to SDL equivalents where both exist (threads/mutex/clipboard/messagebox/dialog/filesystem). Don't propose wrapping those.
- The user is on Windows + PB 6.40 x64 + D3D12 GPU backend. Don't worry about portability concerns unless the user raises them.

# When something goes wrong

- **`pbcompiler` says "Invalid name: same as a command"** → PB reserved name. Rename the public layer (see Naming conventions above).
- **Function pointer returns 0 / GetFunction failed** → typo in `SDL_X` GetFunction string (case-sensitive) or function isn't exported by the runtime SDL3.dll version. Check `SDL3.dll` is the version that matches the header you're consulting.
- **CreateGPUGraphicsPipeline returns 0 with cryptic D3D12 error** → 99% of the time it's an HLSL register space mismatch (see SDL_gpu register conventions above) or a missing depth-stencil format on the pipeline `target_info` when a depth target is attached.
- **Audio plays only one channel, only red shows in textures, garbled data on read** → format enum value is wrong (subsetting bug). Verify against the latest SDL_gpu.h or SDL_audio.h.
- **Crash inside an SDL callback** → the program wasn't built with `--thread`, or the callback wasn't declared as `ProcedureC`, or shared state isn't a module-level `Global`.
- **Garbage data after a `.p-utf8` parameter call** → SDL retained the pointer; switch to raw `*Pointer` with caller-managed `AllocateMemory`.
