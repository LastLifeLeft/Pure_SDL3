; ---------------------------------------------------------------------------
;   Smoke test #22 - Audio Phase B: load and play a real WAV file.
;
;   Flow:
;     1. Pick a WAV: command-line arg if given, otherwise the bundled Windows
;        notification sound at "C:\Windows\Media\Windows Default.wav".
;     2. SDL_LoadWAV fills the audio spec and allocates the PCM buffer.
;     3. Print the file's format (channels, rate, format name, length).
;     4. Open a stream on the default playback device, using the file's own
;        spec so SDL handles any internal resampling/conversion.
;     5. Push the loaded samples, flush, resume, and wait for the queue
;        to drain.
;
;   Also demonstrates ConvertAudioSamples: we convert the loaded samples to
;   48 kHz / stereo float32 before pushing, just to exercise the function
;   and show the conversion ratio (size of input vs output).
;
;   Bonus: GetSilenceValueForFormat is queried so the printout can show what
;   "silence" looks like at byte level for the file's format.
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If OpenConsole() = 0 : MessageRequester("Pure_SDL3", "Failed to open console") : End : EndIf

; --- Pick a WAV path. CLI arg wins; fall back to a known Windows sound.
Define WavPath.s = ProgramParameter(0)
If WavPath = ""
    WavPath = "C:\Windows\Media\Windows Default.wav"
EndIf
PrintN("WAV: " + WavPath)
If FileSize(WavPath) <= 0
    PrintN("File not found or empty - aborting.") : Input() : End
EndIf

; --- Init SDL audio.
If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    PrintN("Failed to load SDL3.dll") : Input() : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_AUDIO)
    PrintN("SDL_Init failed: " + SDL3::GetError()) : Input() : End
EndIf
PrintN("Audio driver: " + SDL3::GetCurrentAudioDriver())

; --- Load the WAV. SDL allocates the buffer; we must FreeMem it later.
Define SrcSpec.SDL3::SDL_AudioSpec
Define *SrcBuf.Integer = AllocateMemory(SizeOf(Integer))   ; receives the pointer
Define *SrcLen.Long    = AllocateMemory(SizeOf(Long))      ; receives the Uint32 length

If Not SDL3::LoadWAV(WavPath, @SrcSpec, *SrcBuf, *SrcLen)
    PrintN("LoadWAV failed: " + SDL3::GetError()) : Input() : End
EndIf

Define *Samples = *SrcBuf\i
Define ByteLen.l = *SrcLen\l
Define BytesPerSample.l = ((SrcSpec\format & $FF) / 8) * SrcSpec\channels
Define FrameCount.l     = ByteLen / BytesPerSample
Define DurationSec.f    = FrameCount * 1.0 / SrcSpec\freq    ; force float math

PrintN("Loaded:")
PrintN("  format    : " + SDL3::GetAudioFormatName(SrcSpec\format) + " (silence byte = " + Str(SDL3::GetSilenceValueForFormat(SrcSpec\format)) + ")")
PrintN("  channels  : " + Str(SrcSpec\channels))
PrintN("  freq      : " + Str(SrcSpec\freq) + " Hz")
PrintN("  bytes     : " + Str(ByteLen))
PrintN("  duration  : " + StrF(DurationSec, 3) + " s")

; --- Convert to a target spec just to demonstrate ConvertAudioSamples.
;     Target: 48 kHz, stereo (channel up-mix or pass-through), float32.
Define DstSpec.SDL3::SDL_AudioSpec
DstSpec\format   = SDL3::#SDL_AUDIO_F32
DstSpec\channels = 2
DstSpec\freq     = 48000

Define *DstBuf.Integer = AllocateMemory(SizeOf(Integer))
Define *DstLen.Long    = AllocateMemory(SizeOf(Long))

If Not SDL3::ConvertAudioSamples(@SrcSpec, *Samples, ByteLen, @DstSpec, *DstBuf, *DstLen)
    PrintN("ConvertAudioSamples failed: " + SDL3::GetError())
    SDL3::FreeMem(*Samples)
    SDL3::Quit() : SDL3::UnloadLibrary() : Input() : End
EndIf

Define *ConvertedSamples = *DstBuf\i
Define ConvertedLen.l = *DstLen\l
PrintN("Converted to " + SDL3::GetAudioFormatName(DstSpec\format) + " / " + Str(DstSpec\channels) + " ch / " + Str(DstSpec\freq) + " Hz")
PrintN("  bytes     : " + Str(ConvertedLen) + " (ratio " + StrF(ConvertedLen * 1.0 / ByteLen, 2) + "x)")

; We no longer need the original WAV bytes - free them.
SDL3::FreeMem(*Samples)

; --- Open a stream on the default device using the CONVERTED spec.
Define *Stream = SDL3::OpenAudioDeviceStream(SDL3::#SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, @DstSpec, 0, 0)
If *Stream = 0
    PrintN("OpenAudioDeviceStream failed: " + SDL3::GetError())
    SDL3::FreeMem(*ConvertedSamples)
    SDL3::Quit() : SDL3::UnloadLibrary() : Input() : End
EndIf
PrintN("Bound to: " + Chr(34) + SDL3::GetAudioDeviceName(SDL3::GetAudioStreamDevice(*Stream)) + Chr(34))

; --- Push + play.
If Not SDL3::PutAudioStreamData(*Stream, *ConvertedSamples, ConvertedLen)
    PrintN("PutAudioStreamData failed: " + SDL3::GetError())
EndIf
SDL3::FlushAudioStream(*Stream)

If Not SDL3::ResumeAudioStreamDevice(*Stream)
    PrintN("ResumeAudioStreamDevice failed: " + SDL3::GetError())
EndIf

PrintN("Playing...")
Repeat
    Delay(50)
Until SDL3::GetAudioStreamQueued(*Stream) = 0
Delay(200)    ; let the device finish playing the last samples

PrintN("Done.")

SDL3::DestroyAudioStream(*Stream)
SDL3::FreeMem(*ConvertedSamples)
FreeMemory(*SrcBuf)
FreeMemory(*SrcLen)
FreeMemory(*DstBuf)
FreeMemory(*DstLen)
SDL3::Quit()
SDL3::UnloadLibrary()
CloseConsole()
