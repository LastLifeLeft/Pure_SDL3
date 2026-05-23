; ---------------------------------------------------------------------------
;   Smoke test #16 - GPU Phase 3A: clear-and-present.
;   The minimum-viable GPU pipeline:
;     1. Create a GPU device
;     2. Claim a window for it (sets up the swapchain)
;     3. Each frame: acquire command buffer, acquire swapchain texture,
;        begin render pass with a CLEAR load-op, end pass, submit.
;   No shaders, no vertex buffers - just clearing the framebuffer to an
;   animated color and presenting it.
;
;   Controls: Esc / window close to quit. SPACE pauses animation.
; ---------------------------------------------------------------------------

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

; --- Create the window -----------------------------------------------------
Define *Win = SDL3::CreateWindow("Pure_SDL3 GPU Demo", 1024, 768, SDL3::#SDL_WINDOW_RESIZABLE)
If *Win = 0
    MessageRequester("Pure_SDL3", "CreateWindow failed: " + SDL3::GetError()) : End
EndIf

; --- Enumerate GPU drivers --------------------------------------------------
Define Info.s = "GPU drivers available:" + Chr(10)
Define I, NumDrv = SDL3::GetNumGPUDrivers()
For I = 0 To NumDrv - 1
    Info + "  " + Str(I) + ": " + SDL3::GetGPUDriver(I) + Chr(10)
Next

; --- Create the GPU device --------------------------------------------------
; Pass SHADERFORMAT_ANY so SDL picks any available driver (D3D12 on Win, Vulkan on Linux, Metal on macOS).
Define *Device = SDL3::CreateGPUDevice(SDL3::#SDL_GPU_SHADERFORMAT_ANY, #False, "")
If *Device = 0
    MessageRequester("Pure_SDL3", "CreateGPUDevice failed: " + SDL3::GetError() + Chr(10) + Chr(10) + Info)
    SDL3::DestroyWindow(*Win) : SDL3::Quit() : End
EndIf

Info + Chr(10) + "Chosen driver: " + SDL3::GetGPUDeviceDriver(*Device) + Chr(10)
Define Formats = SDL3::GetGPUShaderFormats(*Device)
Info + "Supported shader formats bitmask: " + Hex(Formats) + Chr(10)
MessageRequester("Pure_SDL3 GPU", Info)

; --- Claim the window (sets up swapchain) ----------------------------------
If Not SDL3::ClaimWindowForGPUDevice(*Device, *Win)
    MessageRequester("Pure_SDL3", "ClaimWindowForGPUDevice failed: " + SDL3::GetError())
    SDL3::DestroyGPUDevice(*Device) : SDL3::DestroyWindow(*Win) : SDL3::Quit() : End
EndIf

; Show which present modes the swapchain supports
SDL3::WindowSetTitle(*Win, "Pure_SDL3 GPU [" + SDL3::GetGPUDeviceDriver(*Device) + "] -" +
                          " VSYNC=" + Str(SDL3::WindowSupportsGPUPresentMode(*Device, *Win, SDL3::#SDL_GPU_PRESENTMODE_VSYNC)) +
                          " IMMEDIATE=" + Str(SDL3::WindowSupportsGPUPresentMode(*Device, *Win, SDL3::#SDL_GPU_PRESENTMODE_IMMEDIATE)) +
                          " MAILBOX=" + Str(SDL3::WindowSupportsGPUPresentMode(*Device, *Win, SDL3::#SDL_GPU_PRESENTMODE_MAILBOX)))

; --- Render loop ------------------------------------------------------------
Define Event.SDL3::SDL_Event
Define Running.b = #True
Define Paused.b  = #False
Define StartTime.q = ElapsedMilliseconds()
Define PauseAccum.q = 0
Define PauseStart.q

While Running

    While SDL3::PollEvent(@Event)
        Select Event\type
            Case SDL3::#SDL_EVENT_QUIT, SDL3::#SDL_EVENT_WINDOW_CLOSE_REQUESTED
                Running = #False
            Case SDL3::#SDL_EVENT_KEY_DOWN
                Select Event\key\scancode
                    Case SDL3::#SDL_SCANCODE_ESCAPE
                        Running = #False
                    Case SDL3::#SDL_SCANCODE_SPACE
                        If Paused
                            PauseAccum + (ElapsedMilliseconds() - PauseStart)
                            Paused = #False
                        Else
                            PauseStart = ElapsedMilliseconds()
                            Paused = #True
                        EndIf
                EndSelect
        EndSelect
    Wend

    ; --- Compute animated clear color (HSV-like cycle via 3 phase-shifted sines) ---
    Define Elapsed.q
    If Paused
        Elapsed = PauseStart - StartTime - PauseAccum
    Else
        Elapsed = ElapsedMilliseconds() - StartTime - PauseAccum
    EndIf
    Define T.f = Elapsed / 1000.0   ; seconds
    Define ClearR.f = Sin(T)         * 0.4 + 0.5
    Define ClearG.f = Sin(T + 2.094) * 0.4 + 0.5    ; +120 degrees
    Define ClearB.f = Sin(T + 4.188) * 0.4 + 0.5    ; +240 degrees

    ; --- GPU frame ---
    Define *Cmd = SDL3::AcquireGPUCommandBuffer(*Device)
    If *Cmd
        Define *SwapTex = 0
        Define SwapW.l, SwapH.l
        If SDL3::WaitAndAcquireGPUSwapchainTexture(*Cmd, *Win, @*SwapTex, @SwapW, @SwapH)
            If *SwapTex   ; null if window is minimized; still must submit/cancel the cmd buffer
                Define ColorTarget.SDL3::SDL_GPUColorTargetInfo
                ColorTarget\texture           = *SwapTex
                ColorTarget\clear_color\r     = ClearR
                ColorTarget\clear_color\g     = ClearG
                ColorTarget\clear_color\b     = ClearB
                ColorTarget\clear_color\a     = 1.0
                ColorTarget\load_op           = SDL3::#SDL_GPU_LOADOP_CLEAR
                ColorTarget\store_op          = SDL3::#SDL_GPU_STOREOP_STORE

                Define *Pass = SDL3::BeginGPURenderPass(*Cmd, @ColorTarget, 1, 0)
                If *Pass
                    ; No drawing yet - just the clear via the load_op
                    SDL3::EndGPURenderPass(*Pass)
                EndIf
            EndIf
        EndIf
        SDL3::SubmitGPUCommandBuffer(*Cmd)
    EndIf
Wend

SDL3::WaitForGPUIdle(*Device)
SDL3::ReleaseWindowFromGPUDevice(*Device, *Win)
SDL3::DestroyGPUDevice(*Device)
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
