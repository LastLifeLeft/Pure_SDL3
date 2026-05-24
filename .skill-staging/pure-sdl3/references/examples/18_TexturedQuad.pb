; ---------------------------------------------------------------------------
;   Smoke test #18 - GPU Phase 3C: textured rotating quad.
;
;   Flow:
;     1. Build a procedural 64x64 RGBA8 rainbow checkerboard in CPU memory.
;     2. Allocate an SDL_GPUTexture (SAMPLER usage) and a transfer buffer.
;     3. Upload pixels through the transfer buffer via UploadToGPUTexture.
;     4. Create an SDL_GPUSampler with LINEAR/REPEAT settings.
;     5. Pipeline with a vertex layout = position(float3) + UV(float2).
;     6. Indexed draw: 4 vertices, 6 indices (2 triangles forming a quad).
;     7. Each frame: push time uniform, bind pipeline + vertex + index +
;        fragment sampler binding, DrawIndexedPrimitives.
;
;   Controls: Esc / window close to quit.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf


IncludePath #PB_Compiler_FilePath
DataSection
    VertShaderStart:  : IncludeBinary "18_TexturedQuad/quad.vert.dxil" : VertShaderEnd:
    FragShaderStart:  : IncludeBinary "18_TexturedQuad/quad.frag.dxil" : FragShaderEnd:
EndDataSection


Structure Vertex                     ; 20 bytes
    x.f : y.f : z.f                  ; position
    u.f : v.f                        ; UV
EndStructure

Structure VertUniforms Align #PB_Structure_AlignC
    time.f : pad0.f : pad1.f : pad2.f
EndStructure


If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    MessageRequester("Pure_SDL3", "Failed to load SDL3.dll") : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_VIDEO)
    MessageRequester("Pure_SDL3", "SDL_Init failed: " + SDL3::GetError()) : End
EndIf

Define *Win = SDL3::CreateWindow("Pure_SDL3 GPU Textured Quad", 800, 600, SDL3::#SDL_WINDOW_RESIZABLE)
Define *Dev = SDL3::CreateGPUDevice(SDL3::#SDL_GPU_SHADERFORMAT_DXIL, #False, "")
If *Dev = 0
    MessageRequester("Pure_SDL3", "CreateGPUDevice failed: " + SDL3::GetError()) : End
EndIf
If Not SDL3::ClaimWindowForGPUDevice(*Dev, *Win)
    MessageRequester("Pure_SDL3", "ClaimWindowForGPUDevice failed: " + SDL3::GetError()) : End
EndIf
Define SwapFormat.l = SDL3::GetGPUSwapchainTextureFormat(*Dev, *Win)

; --- Shaders --------------------------------------------------------------
Define *EntryPoint = AllocateMemory(8) : PokeS(*EntryPoint, "main", -1, #PB_UTF8)

Define VertInfo.SDL3::SDL_GPUShaderCreateInfo
VertInfo\code_size = ?VertShaderEnd - ?VertShaderStart
VertInfo\code      = ?VertShaderStart
VertInfo\entrypoint = *EntryPoint
VertInfo\format    = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
VertInfo\stage     = SDL3::#SDL_GPU_SHADERSTAGE_VERTEX
VertInfo\num_uniform_buffers = 1
Define *VS = SDL3::CreateGPUShader(*Dev, @VertInfo)

Define FragInfo.SDL3::SDL_GPUShaderCreateInfo
FragInfo\code_size = ?FragShaderEnd - ?FragShaderStart
FragInfo\code      = ?FragShaderStart
FragInfo\entrypoint = *EntryPoint
FragInfo\format    = SDL3::#SDL_GPU_SHADERFORMAT_DXIL
FragInfo\stage     = SDL3::#SDL_GPU_SHADERSTAGE_FRAGMENT
FragInfo\num_samplers = 1            ; one texture+sampler pair
Define *FS = SDL3::CreateGPUShader(*Dev, @FragInfo)

If *VS = 0 Or *FS = 0
    MessageRequester("Pure_SDL3", "Shader creation failed: " + SDL3::GetError()) : End
EndIf

; --- Pipeline -------------------------------------------------------------
Define VBufDesc.SDL3::SDL_GPUVertexBufferDescription
VBufDesc\slot       = 0
VBufDesc\pitch      = SizeOf(Vertex)
VBufDesc\input_rate = SDL3::#SDL_GPU_VERTEXINPUTRATE_VERTEX

Dim VAttrs.SDL3::SDL_GPUVertexAttribute(1)
VAttrs(0)\location = 0 : VAttrs(0)\buffer_slot = 0 : VAttrs(0)\format = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3 : VAttrs(0)\offset = 0
VAttrs(1)\location = 1 : VAttrs(1)\buffer_slot = 0 : VAttrs(1)\format = SDL3::#SDL_GPU_VERTEXELEMENTFORMAT_FLOAT2 : VAttrs(1)\offset = 12

Define ColorTargetDesc.SDL3::SDL_GPUColorTargetDescription
ColorTargetDesc\format = SwapFormat

Define PipelineInfo.SDL3::SDL_GPUGraphicsPipelineCreateInfo
PipelineInfo\vertex_shader   = *VS
PipelineInfo\fragment_shader = *FS
PipelineInfo\vertex_input_state\vertex_buffer_descriptions = @VBufDesc
PipelineInfo\vertex_input_state\num_vertex_buffers     = 1
PipelineInfo\vertex_input_state\vertex_attributes      = @VAttrs(0)
PipelineInfo\vertex_input_state\num_vertex_attributes  = 2
PipelineInfo\primitive_type    = SDL3::#SDL_GPU_PRIMITIVETYPE_TRIANGLELIST
PipelineInfo\rasterizer_state\fill_mode         = SDL3::#SDL_GPU_FILLMODE_FILL
PipelineInfo\rasterizer_state\cull_mode         = SDL3::#SDL_GPU_CULLMODE_NONE
PipelineInfo\rasterizer_state\enable_depth_clip = #True
PipelineInfo\multisample_state\sample_count     = SDL3::#SDL_GPU_SAMPLECOUNT_1
PipelineInfo\target_info\color_target_descriptions = @ColorTargetDesc
PipelineInfo\target_info\num_color_targets         = 1

Define *Pipeline = SDL3::CreateGPUGraphicsPipeline(*Dev, @PipelineInfo)
If *Pipeline = 0
    MessageRequester("Pure_SDL3", "CreateGPUGraphicsPipeline failed: " + SDL3::GetError()) : End
EndIf

; --- Vertex + Index buffers ----------------------------------------------
Define VertCount = 4
Define VertSize = VertCount * SizeOf(Vertex)
Define IndexCount = 6
Define IndexSize = IndexCount * 2     ; 16-bit indices

Define VBI.SDL3::SDL_GPUBufferCreateInfo
VBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_VERTEX : VBI\size = VertSize
Define *VBuf = SDL3::CreateGPUBuffer(*Dev, @VBI)

Define IBI.SDL3::SDL_GPUBufferCreateInfo
IBI\usage = SDL3::#SDL_GPU_BUFFERUSAGE_INDEX : IBI\size = IndexSize
Define *IBuf = SDL3::CreateGPUBuffer(*Dev, @IBI)

; --- Texture (64x64 RGBA8 checkerboard) ----------------------------------
Define TexSize = 64
Define TexBytes = TexSize * TexSize * 4

Define TCI.SDL3::SDL_GPUTextureCreateInfo
TCI\type = SDL3::#SDL_GPU_TEXTURETYPE_2D
TCI\format = SDL3::#SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM
TCI\usage = SDL3::#SDL_GPU_TEXTUREUSAGE_SAMPLER
TCI\width = TexSize : TCI\height = TexSize
TCI\layer_count_or_depth = 1
TCI\num_levels = 1
TCI\sample_count = SDL3::#SDL_GPU_SAMPLECOUNT_1
Define *Tex = SDL3::CreateGPUTexture(*Dev, @TCI)
SDL3::SetGPUTextureName(*Dev, *Tex, "checker")

; --- Sampler --------------------------------------------------------------
Define SCI.SDL3::SDL_GPUSamplerCreateInfo
SCI\min_filter = SDL3::#SDL_GPU_FILTER_LINEAR
SCI\mag_filter = SDL3::#SDL_GPU_FILTER_LINEAR
SCI\mipmap_mode = SDL3::#SDL_GPU_SAMPLERMIPMAPMODE_LINEAR
SCI\address_mode_u = SDL3::#SDL_GPU_SAMPLERADDRESSMODE_REPEAT
SCI\address_mode_v = SDL3::#SDL_GPU_SAMPLERADDRESSMODE_REPEAT
SCI\address_mode_w = SDL3::#SDL_GPU_SAMPLERADDRESSMODE_REPEAT
Define *Sampler = SDL3::CreateGPUSampler(*Dev, @SCI)

; --- Build CPU data: vertices, indices, texture pixels -------------------
; Quad: (-0.5,0.5) (0.5,0.5) (0.5,-0.5) (-0.5,-0.5) with UV (0,0)(1,0)(1,1)(0,1)
Define TotalStaging = VertSize + IndexSize + TexBytes
Define TBI.SDL3::SDL_GPUTransferBufferCreateInfo
TBI\usage = SDL3::#SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD
TBI\size  = TotalStaging
Define *TBuf = SDL3::CreateGPUTransferBuffer(*Dev, @TBI)

Define *Stage = SDL3::MapGPUTransferBuffer(*Dev, *TBuf, #False)
Define *V.Vertex = *Stage
*V\x = -0.6 : *V\y =  0.6 : *V\z = 0.0 : *V\u = 0.0 : *V\v = 0.0   ; top-left
*V + SizeOf(Vertex)
*V\x =  0.6 : *V\y =  0.6 : *V\z = 0.0 : *V\u = 1.0 : *V\v = 0.0   ; top-right
*V + SizeOf(Vertex)
*V\x =  0.6 : *V\y = -0.6 : *V\z = 0.0 : *V\u = 1.0 : *V\v = 1.0   ; bot-right
*V + SizeOf(Vertex)
*V\x = -0.6 : *V\y = -0.6 : *V\z = 0.0 : *V\u = 0.0 : *V\v = 1.0   ; bot-left

Define *Idx.Word = *Stage + VertSize
PokeW(*Idx + 0,  0) : PokeW(*Idx + 2, 1) : PokeW(*Idx + 4, 2)   ; tri 0: TL TR BR
PokeW(*Idx + 6,  0) : PokeW(*Idx + 8, 2) : PokeW(*Idx + 10, 3)  ; tri 1: TL BR BL

; Procedural texture: an 8x8 checkerboard whose "on" cells carry a UV-driven
; rainbow gradient (R = u, G = v, B = 1 - u). "Off" cells are dark navy.
; This makes texture sampling obvious: you can see the cells rotate with the
; quad and the colors smoothly cross each cell thanks to LINEAR filtering.
Define *Pix = *Stage + VertSize + IndexSize
Define Px, Py
Define CellSize = TexSize / 8     ; 8 cells per axis
For Py = 0 To TexSize - 1
    For Px = 0 To TexSize - 1
        Define CellX = Px / CellSize
        Define CellY = Py / CellSize
        Define DR, DG, DB
        If (CellX + CellY) & 1
            ; dark cell
            DR = 12 : DG = 16 : DB = 40
        Else
            ; rainbow cell, gradient across the whole 64x64 image
            DR = (Px * 255) / (TexSize - 1)
            DG = (Py * 255) / (TexSize - 1)
            DB = 255 - DR
        EndIf
        Define *P = *Pix + (Py * TexSize + Px) * 4
        PokeB(*P + 0, DR)
        PokeB(*P + 1, DG)
        PokeB(*P + 2, DB)
        PokeB(*P + 3, 255)
    Next
Next

SDL3::UnmapGPUTransferBuffer(*Dev, *TBuf)

; --- Upload everything in one copy pass ----------------------------------
Define *UpCmd = SDL3::AcquireGPUCommandBuffer(*Dev)
Define *Copy = SDL3::BeginGPUCopyPass(*UpCmd)

; vertices
Define VSrc.SDL3::SDL_GPUTransferBufferLocation
VSrc\transfer_buffer = *TBuf : VSrc\offset = 0
Define VDst.SDL3::SDL_GPUBufferRegion
VDst\buffer = *VBuf : VDst\offset = 0 : VDst\size = VertSize
SDL3::UploadToGPUBuffer(*Copy, @VSrc, @VDst, #False)

; indices
Define ISrc.SDL3::SDL_GPUTransferBufferLocation
ISrc\transfer_buffer = *TBuf : ISrc\offset = VertSize
Define IDst.SDL3::SDL_GPUBufferRegion
IDst\buffer = *IBuf : IDst\offset = 0 : IDst\size = IndexSize
SDL3::UploadToGPUBuffer(*Copy, @ISrc, @IDst, #False)

; texture
Define TSrc.SDL3::SDL_GPUTextureTransferInfo
TSrc\transfer_buffer = *TBuf
TSrc\offset = VertSize + IndexSize
TSrc\pixels_per_row = TexSize   ; tight packing
TSrc\rows_per_layer = TexSize
Define TDst.SDL3::SDL_GPUTextureRegion
TDst\texture = *Tex : TDst\mip_level = 0 : TDst\layer = 0
TDst\x = 0 : TDst\y = 0 : TDst\z = 0
TDst\w = TexSize : TDst\h = TexSize : TDst\d = 1
SDL3::UploadToGPUTexture(*Copy, @TSrc, @TDst, #False)

SDL3::EndGPUCopyPass(*Copy)
SDL3::SubmitGPUCommandBuffer(*UpCmd)
SDL3::ReleaseGPUTransferBuffer(*Dev, *TBuf)

; --- Render loop ----------------------------------------------------------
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

    Define T.f = (ElapsedMilliseconds() - StartTime) / 1000.0
    Define VU.VertUniforms : VU\time = T

    Define *Cmd = SDL3::AcquireGPUCommandBuffer(*Dev)
    If *Cmd
        SDL3::PushGPUVertexUniformData(*Cmd, 0, @VU, SizeOf(VertUniforms))

        Define *SwapTex = 0
        Define SwapW.l, SwapH.l
        If SDL3::WaitAndAcquireGPUSwapchainTexture(*Cmd, *Win, @*SwapTex, @SwapW, @SwapH) And *SwapTex
            Define CT.SDL3::SDL_GPUColorTargetInfo
            CT\texture = *SwapTex
            CT\clear_color\r = 0.05 : CT\clear_color\g = 0.05 : CT\clear_color\b = 0.10 : CT\clear_color\a = 1.0
            CT\load_op = SDL3::#SDL_GPU_LOADOP_CLEAR
            CT\store_op = SDL3::#SDL_GPU_STOREOP_STORE

            Define *Pass = SDL3::BeginGPURenderPass(*Cmd, @CT, 1, 0)
            If *Pass
                SDL3::BindGPUGraphicsPipeline(*Pass, *Pipeline)

                Define VBind.SDL3::SDL_GPUBufferBinding
                VBind\buffer = *VBuf : VBind\offset = 0
                SDL3::BindGPUVertexBuffers(*Pass, 0, @VBind, 1)

                Define IBind.SDL3::SDL_GPUBufferBinding
                IBind\buffer = *IBuf : IBind\offset = 0
                SDL3::BindGPUIndexBuffer(*Pass, @IBind, SDL3::#SDL_GPU_INDEXELEMENTSIZE_16BIT)

                Define TSBind.SDL3::SDL_GPUTextureSamplerBinding
                TSBind\texture = *Tex : TSBind\sampler = *Sampler
                SDL3::BindGPUFragmentSamplers(*Pass, 0, @TSBind, 1)

                SDL3::DrawGPUIndexedPrimitives(*Pass, 6, 1, 0, 0, 0)
                SDL3::EndGPURenderPass(*Pass)
            EndIf
        EndIf
        SDL3::SubmitGPUCommandBuffer(*Cmd)
    EndIf
Wend

SDL3::WaitForGPUIdle(*Dev)
SDL3::ReleaseGPUSampler(*Dev, *Sampler)
SDL3::ReleaseGPUTexture(*Dev, *Tex)
SDL3::ReleaseGPUBuffer(*Dev, *IBuf)
SDL3::ReleaseGPUBuffer(*Dev, *VBuf)
SDL3::ReleaseGPUGraphicsPipeline(*Dev, *Pipeline)
SDL3::ReleaseGPUShader(*Dev, *VS)
SDL3::ReleaseGPUShader(*Dev, *FS)
FreeMemory(*EntryPoint)
SDL3::ReleaseWindowFromGPUDevice(*Dev, *Win)
SDL3::DestroyGPUDevice(*Dev)
SDL3::DestroyWindow(*Win)
SDL3::Quit()
SDL3::UnloadLibrary()
