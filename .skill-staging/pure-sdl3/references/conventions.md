# Pure_SDL3 conventions, gotchas, and architecture (deep dive)

This is the long-form companion to `SKILL.md`. Read it when:
- Adding a new SDL function to the wrapper
- Diagnosing a "function works in C but breaks in PB" symptom
- Doing anything involving callbacks, threads, or by-value struct args
- Touching the GPU pipeline

# Table of contents

- [The 5-layer wrapper architecture](#the-5-layer-wrapper-architecture)
- [Adding a new function — step by step](#adding-a-new-function--step-by-step)
- [PrototypeC type letters](#prototypec-type-letters)
- [PB reserved-name collisions](#pb-reserved-name-collisions)
- [String marshalling: when to use `.p-utf8`](#string-marshalling-when-to-use-p-utf8)
- [Win64 ABI: structs by value](#win64-abi-structs-by-value)
- [Memory ownership cheat sheet](#memory-ownership-cheat-sheet)
- [Callbacks](#callbacks)
- [Enum integrity (the texture-format trap)](#enum-integrity-the-texture-format-trap)
- [Struct layout with `Align #PB_Structure_AlignC`](#struct-layout-with-align-pb_structure_alignc)
- [SDL_gpu HLSL register-space conventions](#sdl_gpu-hlsl-register-space-conventions)
- [DXC compile commands](#dxc-compile-commands)

# The 5-layer wrapper architecture

Every wrapped function appears at *five* places in `Modules/SDL3.pbi`. The file has two big halves:

## `DeclareModule SDL3 ... EndDeclareModule` (everything public)

1. **Constants** — `#SDL_X = value`. Constants keep their full `SDL_` prefix so the wiki maps 1:1.
2. **Structures** — `Structure SDL_X Align #PB_Structure_AlignC ... EndStructure`. Structs also keep their `SDL_` prefix.
3. **Declares** — `Declare.ReturnType X(args)`. **The name drops `SDL_`.**

## `Module SDL3 ... EndModule` (private + implementations)

4. **PrototypeC** — the C signature for PB. `PrototypeC.ReturnType Proto_X(args)`.
5. **Global function pointer** — `Global pX.Proto_X`. Initially zero; filled in by `LoadLibrary`.
6. **`GetFunction` in `LoadLibrary`** — `pX = GetFunction(Library, "SDL_X")`. The string must match the SDL export exactly (case-sensitive).
7. **Public Procedure** — `Procedure.ReturnType X(args) ... pX(args) ... EndProcedure`. The thin wrapper that calls through the function pointer.

The layout means a single function has five edits scattered across the file. PB will compile if you add 4 of 5 — the missing one fails at runtime with a NULL call.

# Adding a new function — step by step

Worked example: adding (hypothetical) `SDL_DoTheThing(SDL_Window *win, int count, const char *label)` that returns `bool`.

## Step 1: get the exact prototype

Fetch from headers — never guess:

```
WebFetch https://raw.githubusercontent.com/libsdl-org/SDL/main/include/SDL3/SDL_video.h
```

Also check the wiki for ownership notes ("returned string is yours to free" / "static, do not free"):

```
WebFetch https://wiki.libsdl.org/SDL3/SDL_DoTheThing
```

## Step 2: identify the right section

Grep for an existing function in the same category:

```
Grep "Declare.b ShowWindow" Modules/SDL3.pbi
```

Land near it. Each category has its own block in each of the 5 layers — find that block in all 5 places.

## Step 3: write the Declare

The name drops `SDL_`. PB return-type letter goes after the dot:

```purebasic
Declare.b DoTheThing(*Win, Count.l, Label.s)
```

Add it within the right `;{ Section ... ;}` block.

## Step 4: write the PrototypeC

```purebasic
PrototypeC.b Proto_DoTheThing(*Win, Count.l, Label.p-utf8)
```

Note: PrototypeC parameter types describe the C ABI, not PB type semantics. `.p-utf8` is fine for short-lived strings (see lifetime section below).

## Step 5: write the function-pointer Global

```purebasic
Global pDoTheThing.Proto_DoTheThing
```

## Step 6: hook it up in `LoadLibrary`

```purebasic
pDoTheThing = GetFunction(Library, "SDL_DoTheThing")
```

The string must be the exact SDL export.

## Step 7: write the public Procedure

```purebasic
Procedure.b DoTheThing(*Win, Count.l, Label.s)
    ProcedureReturn pDoTheThing(*Win, Count, Label)
EndProcedure
```

If there's marshalling work (e.g., handling NULL strings or freeing SDL-allocated output), do it here.

## Step 8: try to compile

```
pbcompiler.exe path/to/SomeExample.pb --check --thread
```

If PB complains "Invalid name: same as a command", you hit a reserved name (see next section). Rename the public Declare + Procedure.

# PrototypeC type letters

PB's type-letter suffixes for PrototypeC args:

| Letter | PB type | Width | Signed | Use for |
|---|---|---|---|---|
| `.b` | Byte | 1 byte | yes | `Sint8`, also `bool` (only AL is read) |
| `.a` | Ascii | 1 byte | no | `Uint8` |
| `.w` | Word | 2 bytes | yes | `Sint16` |
| `.u` | Unicode (treated as UWord here) | 2 bytes | no | `Uint16` |
| `.l` | Long | 4 bytes | yes | `Sint32`, `int`, `Uint32` (bit pattern matches) |
| `.q` | Quad | 8 bytes | yes | `Sint64`, `size_t` on x64, `Uint64` |
| `.f` | Float | 4 bytes | n/a | `float` |
| `.d` | Double | 8 bytes | n/a | `double` |
| `.i` | Integer | 8 bytes on x64 | yes | pointer-sized int, function return values that are pointers |
| `.s` | String | varies | n/a | PB-managed string (DO NOT use in PrototypeC) |
| `.p-utf8` | UTF-8 cstring | varies | n/a | C `const char *` for *short-lived* strings — temp buffer freed when call returns |

For return type: `PrototypeC.X Proto_Foo(...)`. `.b` is correct for C `bool` returns even though it only stores 1 byte — the x64 ABI puts the bool in AL.

# PB reserved-name collisions

PB reserves certain names from its built-in libraries, even inside a module. Confirmed renames in our wrapper:

| Original SDL name | PB wrapper name | Reason |
|---|---|---|
| `SDL_Log` | `LogApp` | PB Math: `Log()` |
| `SDL_Delay` | `DelayMs` | PB System: `Delay()` |
| `SDL_HideWindow` | `WindowHide` | PB Window: `HideWindow()` |
| `SDL_GetWindowTitle` | `WindowGetTitle` | PB Window: `GetWindowTitle()` |
| `SDL_SetWindowTitle` | `WindowSetTitle` | PB Window: `SetWindowTitle()` |
| `SDL_CreateTexture` | `TextureCreate` | PB Texture: `CreateTexture()` |
| `SDL_GetCurrentDirectory` | `GetCWD` | PB FileSystem: `GetCurrentDirectory()` |
| `mod` (struct field) | `keymod` (in `SDL_KeyboardEvent`) | `Mod` is the PB integer modulo operator |

Strategy for new functions: try the build, see if PB rejects. The wrapper layer collision only affects the public `Declare` and `Procedure` — `Proto_X` and `pX` are prefixed and safe.

Common SDL function names that *probably* will collide if added: anything containing `Open`, `Read`, `Write`, `Close`, `Date`, `Time`, `Match` … but always check by trying. The PB reserved-name list isn't fully documented.

# String marshalling: when to use `.p-utf8`

`.p-utf8` is great for the common case (caller passes a string, SDL reads it, returns) — but it has a sharp lifetime:

> When you declare a `PrototypeC` parameter as `.p-utf8`, PB allocates a temporary UTF-8 buffer for the duration of the call. **It frees that buffer when the call returns.**

So:

### Safe to use `.p-utf8` — SDL reads the string and is done

Example: `SDL_SetHint(name, value)` — both strings consumed before return. `SDL_LoadWAV(path, ...)` — path read for `fopen`, done. `SDL_GetHint(name)` — same.

### DO NOT use `.p-utf8` — SDL retains the pointer or NULL has special meaning

- **SDL retains the pointer.** Example: `SDL_GPUShaderCreateInfo\entrypoint` is `const char *`, kept by the device for the lifetime of the shader. If the wrapper passed a `.p-utf8`, the buffer would be freed before the shader is used → garbage entrypoint → crash. Workaround: allocate manually with `AllocateMemory` + `PokeS(*p, "main", -1, #PB_UTF8)`, store the pointer in the struct, free it after `ReleaseGPUShader`.
- **NULL has special meaning.** `SDL_CreateGPUDevice(format, debug, name)`: passing `name=NULL` lets SDL pick the best driver; passing `""` would pin to a driver named `""` (i.e., fail). PB's `.p-utf8` of `""` allocates a 1-byte empty cstring — not NULL. Workaround: declare the PrototypeC param as `*Pointer`, and have the public Procedure pass `0` when the PB string is `""`, else allocate + poke + call + free.

Look for `PrototypeC.*\*Name\b` in the wrapper — those are the manually-pointer-managed cases.

### Reverse direction: reading strings from SDL

For `const char *` *returned* by SDL: take the result as `.i` (pointer), then `PeekS(*p, -1, #PB_UTF8)`. If SDL-allocated, free with `SDL3::FreeMem` (alias for `SDL_free`) AFTER the PeekS copy is made. Static SDL-owned strings (most error messages, format names, audio driver names) must NOT be freed.

# Win64 ABI: structs by value

Windows x64 calling convention rule:

> Structs of size 1, 2, 4, or 8 bytes are passed by value in a register. **Structs of any other size are passed by hidden pointer**: the caller copies the struct to a temporary on its stack and passes the address in the register/stack slot.

This matters when an SDL function takes a struct *by value* in C:

```c
void SDL_SetGPUBlendConstants(SDL_GPURenderPass *pass, SDL_FColor blend);
                                                      ^^^^^^^^^^^^^^
                            // SDL_FColor is 4 floats = 16 bytes -> passed by hidden pointer
```

In our wrapper:

```purebasic
; PrototypeC parameter declared as *Pointer to match what the ABI actually wants:
PrototypeC   Proto_SetGPUBlendConstants(*RenderPass, *BlendConstants)

; Public procedure takes the struct as a normal pointer-to-struct in PB style:
Procedure SetGPUBlendConstants(*RenderPass, *BlendConstants.SDL_FColor)
    pSetGPUBlendConstants(*RenderPass, *BlendConstants)
EndProcedure
```

The caller writes `Define BC.SDL3::SDL_FColor : BC\r = 1.0 ... : SDL3::SetGPUBlendConstants(*Pass, @BC)`. The `@` matches the by-hidden-pointer ABI exactly.

If we instead declared it `PrototypeC ... blend.SDL_FColor` (by value), PB would push the 16 bytes onto the stack in a way the C function isn't expecting → crash or garbage.

The same rule applies for return values: structs >8 bytes are returned via a hidden first pointer arg. We haven't hit this yet because SDL3 avoids returning large structs by value.

# Memory ownership cheat sheet

Mixed PB and SDL allocations live side-by-side. Two free functions, two rules:

| Allocator | Freed with | Used for |
|---|---|---|
| `AllocateMemory(size)` (PB) | `FreeMemory(*p)` (PB) | Anything PB code allocates: vertex buffers staged in CPU, PB-side strings, temporary copies |
| `SDL_*` allocation (SDL) | `SDL3::FreeMem(*p)` | SDL-allocated arrays/strings the caller owns |

**Don't cross the streams.** `FreeMemory()` on an SDL pointer or `SDL3::FreeMem()` on a PB pointer corrupts the wrong heap.

### What SDL allocates and you must free

- `GetKeyboards`, `GetMice`, `GetJoysticks`, `GetGamepads` → arrays of IDs → `SDL3::FreeMem`
- `GetAudioPlaybackDevices`, `GetAudioRecordingDevices` → arrays of device IDs → `SDL3::FreeMem`
- `GetPreferredLocales` → array of `*SDL_Locale` → `SDL3::FreeMem`
- `LoadWAV(_IO)`, `ConvertAudioSamples` output buffers → `SDL3::FreeMem`
- `LoadFile`, `LoadFile_IO` → byte buffer → `SDL3::FreeMem`
- `GetTouchFingers`, `GetSensors`, `GetDisplays`, `GetWindows`, `GetGamepadBindings` → arrays → `SDL3::FreeMem`
- Channel maps from `GetAudioDeviceChannelMap`, `GetAudioStream*ChannelMap` → `SDL3::FreeMem`

### What SDL owns and you must NOT free

- `GetError()`, `GetCurrentAudioDriver()`, `GetAudioFormatName()`, `GetAudioDeviceName()`, `GetGPUDeviceDriver()`, `GetGPUDriver()`, `GetBasePath()` and all other "returns a string" calls that don't say "caller frees" in the doc

### Cases where the wrapper handles the free for you

- `GetPrefPath`, `GetCWD` — SDL allocates, the wrapper procedure copies to a PB string + frees. You receive a clean PB string and don't free anything.

# Callbacks

SDL exposes several callback typedefs. To pass one from PB:

1. **Declare with `ProcedureC`** — this gives cdecl/SDLCALL calling convention, matching SDL's `SDLCALL`.
2. **Match the C parameter order exactly** — including hidden arguments like `userdata`.
3. **Compile with `--thread`** — SDL calls these on its own threads (audio thread, timer thread). Without `--thread`, PB's string runtime is not thread-safe.
4. **Shared state must be `Global`** — local variables don't persist across calls, and PB only initialises Globals once. Single 8-byte aligned writes (Quad, pointer, Double) are atomic on x64; for anything more complex, use a Mutex from PB.
5. **The wrapper takes a `*Callback` pointer** — pass `@MyCallback()` (with parens, no args) to get the procedure's address.

Example (Audio Phase D, from `references/examples/24_CallbackSiren.pb`):

```purebasic
Global Phase.d = 0.0
Global SampleRate.l = 48000

ProcedureC SirenCallback(*UserData, *Stream, AdditionalAmount.l, TotalAmount.l)
    Protected SampleCount.l = AdditionalAmount / 4   ; F32 mono = 4 bytes
    Protected *Buf = AllocateMemory(SampleCount * 4)
    ; ... fill *Buf with samples; mutate Phase global ...
    SDL3::PutAudioStreamData(*Stream, *Buf, SampleCount * 4)
    FreeMemory(*Buf)
EndProcedure

; Later:
SDL3::SetAudioStreamGetCallback(*Stream, @SirenCallback(), 0)
```

Compile with `--thread`. The siren plays continuously, driven entirely by the audio thread.

Timer callbacks: `ProcedureC.l TickCallback(*ud, id, interval)` — return value is the next interval (0 = stop). See `25_Timer.pb`.

Directory enumeration: `ProcedureC.l ListEntry(*ud, *dirname, *filename)` — strings are raw `*Pointer` (PeekS the UTF-8 inside), return value is `SDL_ENUM_CONTINUE` / `_SUCCESS` / `_FAILURE`. See `28_EnvInfo.pb`.

# Enum integrity (the texture-format trap)

The wrapper ships **complete** enums, not subsets. This is critical — here's why:

We initially wrapped only the "common" `SDL_GPUTextureFormat` values. `R8G8B8A8_UNORM` was at index 16 (counted from the *exposed subset* starting at 0/INVALID), so we set `#SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM = 16`. But the *real* enum has many entries before it: `R8G8B8A8_UNORM` is actually `4`. Value 16 is `BC4_R_UNORM` — a compressed single-channel format.

Symptom: textures rendered red-only with corrupted patterns.

Fix: wrap the entire 105-entry `SDL_GPUTextureFormat` enum with the correct integer indices. **Same rule for every other SDL enum**: always ship the complete set, not a curated subset.

When adding a new enum: fetch the full header, count from 0, include every entry. If the enum is gigantic (105+ values), wrap them all anyway — they're cheap.

# Struct layout with `Align #PB_Structure_AlignC`

Every wrapper struct uses `Align #PB_Structure_AlignC`. This tells PB to insert C-style padding so the struct binary-matches what C produces with `#pragma pack` defaults on Windows x64:

- Each field aligned to the smaller of (its size, 8)
- Trailing padding inserted before each larger-aligned field
- Total struct size padded up to its largest alignment

When adding a struct: match C field order exactly, and **don't add manual padding** — PB inserts it automatically when the directive is present. Manually-added padding fields will double-pad the struct and break the layout.

Verify with `SizeOf(SDL_X)` in PB compared to `sizeof(SDL_X)` from a quick C compile — they should match.

Already-existing structs are correct; trust them. Suspicious cases:
- Strings of `.b` (bool) at the end of a struct may need trailing padding bytes. C tightly packs them, PB does the same with `#PB_Structure_AlignC`.

# SDL_gpu HLSL register-space conventions

SDL_gpu's D3D12 backend uses specific HLSL register spaces. **Default `space0` will fail pipeline creation.** Use these conventions in your `.hlsl`:

| Resource | Vertex shader | Pixel shader | Compute shader |
|---|---|---|---|
| Uniform buffers (`cbuffer`) | `register(bN, space1)` | `register(bN, space3)` | `register(bN, space*)` (varies) |
| Samplers | `register(sN, space0)` | `register(sN, space2)` | – |
| Sampled textures (Texture2D etc.) | `register(tN, space0)` | `register(tN, space2)` | – |
| Storage textures (RWTexture2D) | `register(uN, space0)` | `register(uN, space1)` | – |
| Storage buffers | `register(tN, space0)` | `register(tN, space1)` | – |

(N = the SDL `location` / slot.)

Vertex inputs use `TEXCOORD<n>` semantics where n matches the SDL location:

```hlsl
struct VSInput {
    float3 position : TEXCOORD0;    // SDL vertex attribute location 0
    float2 uv       : TEXCOORD1;    // location 1
    float4 color    : TEXCOORD2;    // location 2
};
```

VS output → PS input signature: SDL's D3D12 backend signature linker is strict.
- Use `SV_POSITION` on the VS output position. **Also include it in the PS input struct** even if you don't read it — the signatures must match register-by-register.
- For other interpolated values, use `COLOR<n>` semantics (yes, even for non-color data — D3D12 just needs *some* name).
- If you have a VS output `float2 uv : COLOR0`, the PS input must also be `float2 uv : COLOR0`. Don't rename between stages.

Example (from `references/examples/18_TexturedQuad/`):

```hlsl
// quad.vert.hlsl
cbuffer VertUniforms : register(b0, space1) {  // VS uniforms = space1
    float time;
    float pad0, pad1, pad2;
};
struct VSInput { float3 position : TEXCOORD0; float2 uv : TEXCOORD1; };
struct VSOutput { float4 position : SV_POSITION; float2 uv : COLOR0; };
VSOutput main(VSInput input) { /* ... */ }

// quad.frag.hlsl
Texture2D    Tex  : register(t0, space2);  // PS texture = space2
SamplerState Samp : register(s0, space2);  // PS sampler = space2
struct PSInput { float4 position : SV_POSITION; float2 uv : COLOR0; };
                                ^^^^^^^^^^^^^^^                       
                          // must be present even though unused
float4 main(PSInput input) : SV_TARGET { return Tex.Sample(Samp, input.uv); }
```

# DXC compile commands

The user has DXC at `D:\Tools\DXC\bin\x64\dxc.exe`. Standard invocations:

```bash
"D:\Tools\DXC\bin\x64\dxc.exe" -T vs_6_0 -E main -Fo my.vert.dxil my.vert.hlsl
"D:\Tools\DXC\bin\x64\dxc.exe" -T ps_6_0 -E main -Fo my.frag.dxil my.frag.hlsl
"D:\Tools\DXC\bin\x64\dxc.exe" -T cs_6_0 -E main -Fo my.comp.dxil my.comp.hlsl
```

The compiled `.dxil` is embedded into the PB exe via `IncludeBinary`:

```purebasic
IncludePath #PB_Compiler_FilePath
DataSection
    VSStart: : IncludeBinary "MyDemo/my.vert.dxil" : VSEnd:
    PSStart: : IncludeBinary "MyDemo/my.frag.dxil" : PSEnd:
EndDataSection
```

Then in code:

```purebasic
Define VSInfo.SDL3::SDL_GPUShaderCreateInfo
VSInfo\code_size  = ?VSEnd - ?VSStart
VSInfo\code       = ?VSStart
VSInfo\entrypoint = *EntryPointBuf      ; pre-allocated AllocateMemory(8) with "main"
VSInfo\format     = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
VSInfo\stage      = SDL3::#SDL_GPU_SHADERSTAGE_VERTEX
VSInfo\num_uniform_buffers = 1          ; how many cbuffers the VS uses
Define *VS = SDL3::CreateGPUShader(*Dev, @VSInfo)
```

Important: `entrypoint` is a pointer SDL retains. Don't pass via `.p-utf8` (would be freed). The convention in examples is to `AllocateMemory(8)` + `PokeS(*EntryPoint, "main", -1, #PB_UTF8)` once at startup, share the pointer across all shaders, `FreeMemory` at the end.

DXIL output isn't directly executable — it's only consumed by SDL_gpu's D3D12 backend (or via DXIL→SPIR-V cross-compile on Vulkan).
