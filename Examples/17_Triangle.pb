; ---------------------------------------------------------------------------
;   Smoke test #17 - GPU Phase 3B: the canonical rainbow triangle.
;
;   This is the "hello world" of every modern GPU API. The pipeline:
;     1. Compile shaders externally (compile.bat in 17_Triangle/) - DXIL bytes
;        are embedded with IncludeBinary at compile time.
;     2. Create vertex + fragment SDL_GPUShader from those bytes.
;     3. Build an SDL_GPUGraphicsPipeline describing vertex layout + state.
;     4. Allocate an SDL_GPUBuffer for vertex data + a transfer buffer for
;        the staging upload. Use a copy pass to move staging -> GPU buffer.
;     5. Each frame: render pass -> bind pipeline -> bind vertex buffer
;        -> draw 3 vertices -> end pass.
;
;   Controls: Esc / window close to quit.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf


; --- Pre-compiled DXIL shader bytecode (run compile.bat to regenerate) -----
; Anchor IncludeBinary paths to this .pb's own directory (IncludePath above
; was redirected to the Modules folder for SDL3.pbi).
IncludePath #PB_Compiler_FilePath
DataSection
    VertShaderStart:
        IncludeBinary "17_Triangle/triangle.vert.dxil"
    VertShaderEnd:
    FragShaderStart:
        IncludeBinary "17_Triangle/triangle.frag.dxil"
    FragShaderEnd:
EndDataSection

; --- Vertex data: 3 vertices, each (x,y,z, r,g,b) = 24 bytes per vertex ----
; CCW winding (top, bottom-left, bottom-right) so default front-face culling works.
Structure Vertex
    x.f : y.f : z.f
    r.f : g.f : b.f
EndStructure

; --- Uniform data layouts (must match the HLSL cbuffer layouts) ------------
; HLSL cbuffer rules: members pack into 16-byte rows. Four floats fit one row,
; so 16 bytes total each for the trivial uniform structs below.
Structure VertUniforms Align #PB_Structure_AlignC
    time.f
    scale.f
    pad0.f
    pad1.f
EndStructure
Structure FragUniforms Align #PB_Structure_AlignC
    brightness.f
    pad0.f
    pad1.f
    pad2.f
EndStructure


If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    MessageRequester("Pure_SDL3", "Failed to load SDL3.dll") : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_VIDEO)
    MessageRequester("Pure_SDL3", "SDL_Init failed: " + SDL3::GetError()) : End
EndIf

; --- Window + GPU device ---------------------------------------------------
Define *Win = SDL3::CreateWindow("Pure_SDL3 GPU Triangle", 800, 600, SDL3::#SDL_WINDOW_RESIZABLE)
If *Win = 0
    MessageRequester("Pure_SDL3", "CreateWindow failed: " + SDL3::GetError()) : End
EndIf

; Tell SDL we have DXIL shaders specifically (we're DXIL-only for now).
; Set the second arg to #True to turn on the D3D12 debug layer - validation
; messages go to OutputDebugString (visible in DebugView / Visual Studio Output).
Define *Dev = SDL3::CreateGPUDevice(SDL3::#SDL_GPU_SHADERFORMAT_DXIL, #False, "")
If *Dev = 0
    MessageRequester("Pure_SDL3", "CreateGPUDevice failed: " + SDL3::GetError())
    SDL3::DestroyWindow(*Win) : SDL3::Quit() : End
EndIf

If Not SDL3::ClaimWindowForGPUDevice(*Dev, *Win)
    MessageRequester("Pure_SDL3", "ClaimWindowForGPUDevice failed: " + SDL3::GetError())
    SDL3::DestroyGPUDevice(*Dev) : SDL3::DestroyWindow(*Win) : SDL3::Quit() : End
EndIf

; Swapchain format we'll target with the pipeline
Define SwapFormat.l = SDL3::GetGPUSwapchainTextureFormat(*Dev, *Win)

; --- Create vertex + fragment shaders --------------------------------------
Define VertInfo.SDL3::SDL_GPUShaderCreateInfo
VertInfo\code_size      = ?VertShaderEnd - ?VertShaderStart
VertInfo\code           = ?VertShaderStart
Define *EntryPoint = AllocateMemory(8)
PokeS(*EntryPoint, "main", -1, #PB_UTF8)
VertInfo\entrypoint     = *EntryPoint
VertInfo\format         = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
VertInfo\stage          = SDL3::#SDL_GPU_SHADERSTAGE_VERTEX
VertInfo\num_samplers   = 0
VertInfo\num_storage_textures = 0
VertInfo\num_storage_buffers  = 0
VertInfo\num_uniform_buffers  = 1     ; cbuffer VertUniforms at b0

Define *VertShader = SDL3::CreateGPUShader(*Dev, @VertInfo)
If *VertShader = 0
    MessageRequester("Pure_SDL3", "CreateGPUShader (vert) failed: " + SDL3::GetError()) : End
EndIf

Define FragInfo.SDL3::SDL_GPUShaderCreateInfo
FragInfo\code_size      = ?FragShaderEnd - ?FragShaderStart
FragInfo\code           = ?FragShaderStart
FragInfo\entrypoint     = *EntryPoint
FragInfo\format         = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
FragInfo\stage          = SDL3::#SDL_GPU_SHADERSTAGE_FRAGMENT
FragInfo\num_uniform_buffers = 1      ; cbuffer FragUniforms at b0

Define *FragShader = SDL3::CreateGPUShader(*Dev, @FragInfo)
If *FragShader = 0
    MessageRequester("Pure_SDL3", "CreateGPUShader (frag) failed: " + SDL3::GetError()) : End
EndIf

; --- Build the graphics pipeline -------------------------------------------
; Vertex layout: one buffer slot, two attributes (POSITION as FLOAT3, COLOR as FLOAT3)
Define VBufDesc.SDL3::SDL_GPUVertexBufferDescription
VBufDesc\slot               = 0
VBufDesc\pitch              = SizeOf(Vertex)   ; 24
VBufDesc\input_rate         = SDL3::#SDL_GPU_VERTEXINPUTRATE_VERTEX
VBufDesc\instance_step_rate = 0

Dim VAttrs.SDL3::SDL_GPUVertexAttribute(1)
VAttrs(0)\location    = 0    ; POSITION
VAttrs(0)\buffer_slot = 0
VAttrs(0)\format      = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3
VAttrs(0)\offset      = 0    ; pos at start of vertex
VAttrs(1)\location    = 1    ; COLOR
VAttrs(1)\buffer_slot = 0
VAttrs(1)\format      = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3
VAttrs(1)\offset      = 12   ; color is 3 floats in (after position)

; Color target description matching the swapchain format
Define ColorTargetDesc.SDL3::SDL_GPUColorTargetDescription
ColorTargetDesc\format = SwapFormat
; blend_state left zero-initialized = no blending (default values are fine)

Define PipelineInfo.SDL3::SDL_GPUGraphicsPipelineCreateInfo
PipelineInfo\vertex_shader                              = *VertShader
PipelineInfo\fragment_shader                            = *FragShader
PipelineInfo\vertex_input_state\vertex_buffer_descriptions = @VBufDesc
PipelineInfo\vertex_input_state\num_vertex_buffers      = 1
PipelineInfo\vertex_input_state\vertex_attributes       = @VAttrs(0)
PipelineInfo\vertex_input_state\num_vertex_attributes   = 2
PipelineInfo\primitive_type                             = SDL3::#SDL_GPU_PRIMITIVETYPE_TRIANGLELIST

; Default rasterizer state: fill mode, no culling. enable_depth_clip = true is required
; for D3D12 (false means depth CLAMP behavior, which needs a separate feature flag).
PipelineInfo\rasterizer_state\fill_mode         = SDL3::#SDL_GPU_FILLMODE_FILL
PipelineInfo\rasterizer_state\cull_mode         = SDL3::#SDL_GPU_CULLMODE_NONE
PipelineInfo\rasterizer_state\front_face        = SDL3::#SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE
PipelineInfo\rasterizer_state\enable_depth_clip = #True

; Default multisample state (sample_count = 1 = no MSAA)
PipelineInfo\multisample_state\sample_count = SDL3::#SDL_GPU_SAMPLECOUNT_1

; Default depth/stencil disabled (no depth target on this pipeline)

PipelineInfo\target_info\color_target_descriptions = @ColorTargetDesc
PipelineInfo\target_info\num_color_targets         = 1
PipelineInfo\target_info\has_depth_stencil_target  = #False

Define *Pipeline = SDL3::CreateGPUGraphicsPipeline(*Dev, @PipelineInfo)
If *Pipeline = 0
    MessageRequester("Pure_SDL3", "CreateGPUGraphicsPipeline failed: " + SDL3::GetError()) : End
EndIf

; --- Create the GPU-side vertex buffer + upload via copy pass --------------
Define VertexCount = 3
Define VertexBufSize = VertexCount * SizeOf(Vertex)   ; 3 * 24 = 72

Define BufCI.SDL3::SDL_GPUBufferCreateInfo
BufCI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_VERTEX
BufCI\size  = VertexBufSize
Define *VertexBuf = SDL3::CreateGPUBuffer(*Dev, @BufCI)
SDL3::SetGPUBufferName(*Dev, *VertexBuf, "triangle vertices")

Define TransCI.SDL3::SDL_GPUTransferBufferCreateInfo
TransCI\usage = SDL3::#SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD
TransCI\size  = VertexBufSize
Define *Transfer = SDL3::CreateGPUTransferBuffer(*Dev, @TransCI)

; Map the transfer buffer, write our 3 vertices, unmap
Define *Mapped.Vertex = SDL3::MapGPUTransferBuffer(*Dev, *Transfer, #False)
If *Mapped = 0
    MessageRequester("Pure_SDL3", "MapGPUTransferBuffer failed: " + SDL3::GetError()) : End
EndIf
*Mapped\x = 0.0  : *Mapped\y =  0.7 : *Mapped\z = 0.0
*Mapped\r = 1.0  : *Mapped\g = 0.0  : *Mapped\b = 0.0    ; top - red
*Mapped + SizeOf(Vertex)
*Mapped\x = -0.7 : *Mapped\y = -0.7 : *Mapped\z = 0.0
*Mapped\r = 0.0  : *Mapped\g = 1.0  : *Mapped\b = 0.0    ; bot-left - green
*Mapped + SizeOf(Vertex)
*Mapped\x =  0.7 : *Mapped\y = -0.7 : *Mapped\z = 0.0
*Mapped\r = 0.0  : *Mapped\g = 0.0  : *Mapped\b = 1.0    ; bot-right - blue

SDL3::UnmapGPUTransferBuffer(*Dev, *Transfer)

; Upload: transfer -> VertexBuf
Define UpCmd = SDL3::AcquireGPUCommandBuffer(*Dev)
Define *Copy = SDL3::BeginGPUCopyPass(UpCmd)
Define UpSrc.SDL3::SDL_GPUTransferBufferLocation
UpSrc\transfer_buffer = *Transfer
UpSrc\offset = 0
Define UpDst.SDL3::SDL_GPUBufferRegion
UpDst\buffer = *VertexBuf
UpDst\offset = 0
UpDst\size   = VertexBufSize
SDL3::UploadToGPUBuffer(*Copy, @UpSrc, @UpDst, #False)
SDL3::EndGPUCopyPass(*Copy)
SDL3::SubmitGPUCommandBuffer(UpCmd)

; Transfer buffer no longer needed after upload completes (queued)
SDL3::ReleaseGPUTransferBuffer(*Dev, *Transfer)

; --- Render loop -----------------------------------------------------------
Define Event.SDL3::SDL_Event
Define Running.b = #True
Define StartTime.q = ElapsedMilliseconds()

While Running
    While SDL3::PollEvent(@Event)
        Select Event\type
            Case SDL3::#SDL_EVENT_QUIT, SDL3::#SDL_EVENT_WINDOW_CLOSE_REQUESTED
                Running = #False
            Case SDL3::#SDL_EVENT_KEY_DOWN
                If Event\key\scancode = SDL3::#SDL_SCANCODE_ESCAPE
                    Running = #False
                EndIf
        EndSelect
    Wend

    ; --- Per-frame animation values ---
    Define T.f = (ElapsedMilliseconds() - StartTime) / 1000.0  ; seconds elapsed
    Define VU.VertUniforms
    VU\time  = T
    VU\scale = 0.85 + Sin(T * 2.0) * 0.15   ; breathe between 0.70 and 1.00

    Define FU.FragUniforms
    FU\brightness = 0.6 + (Sin(T * 3.0) * 0.5 + 0.5) * 0.4   ; pulse 0.6..1.0

    Define *Cmd = SDL3::AcquireGPUCommandBuffer(*Dev)
    If *Cmd
        ; Uniforms can be pushed any time between Acquire and Submit.
        ; SDL stages them and binds at the next draw.
        SDL3::PushGPUVertexUniformData(*Cmd,   0, @VU, SizeOf(VertUniforms))
        SDL3::PushGPUFragmentUniformData(*Cmd, 0, @FU, SizeOf(FragUniforms))

        Define *SwapTex = 0
        Define SwapW.l, SwapH.l
        If SDL3::WaitAndAcquireGPUSwapchainTexture(*Cmd, *Win, @*SwapTex, @SwapW, @SwapH) And *SwapTex
            Define CT.SDL3::SDL_GPUColorTargetInfo
            CT\texture       = *SwapTex
            CT\clear_color\r = 0.07 : CT\clear_color\g = 0.08 : CT\clear_color\b = 0.12 : CT\clear_color\a = 1.0
            CT\load_op       = SDL3::#SDL_GPU_LOADOP_CLEAR
            CT\store_op      = SDL3::#SDL_GPU_STOREOP_STORE

            Define *Pass = SDL3::BeginGPURenderPass(*Cmd, @CT, 1, 0)
            If *Pass
                SDL3::BindGPUGraphicsPipeline(*Pass, *Pipeline)
                Define Binding.SDL3::SDL_GPUBufferBinding
                Binding\buffer = *VertexBuf
                Binding\offset = 0
                SDL3::BindGPUVertexBuffers(*Pass, 0, @Binding, 1)
                SDL3::DrawGPUPrimitives(*Pass, 3, 1, 0, 0)
                SDL3::EndGPURenderPass(*Pass)
            EndIf
        EndIf
        SDL3::SubmitGPUCommandBuffer(*Cmd)
    EndIf
Wend

SDL3::WaitForGPUIdle(*Dev)
SDL3::ReleaseGPUBuffer(*Dev, *VertexBuf)
SDL3::ReleaseGPUGraphicsPipeline(*Dev, *Pipeline)
SDL3::ReleaseGPUShader(*Dev, *VertShader)
SDL3::ReleaseGPUShader(*Dev, *FragShader)
FreeMemory(*EntryPoint)
SDL3::ReleaseWindowFromGPUDevice(*Dev, *Win)
SDL3::DestroyGPUDevice(*Dev)
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
