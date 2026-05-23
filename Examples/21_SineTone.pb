; ---------------------------------------------------------------------------
;   Smoke test #21 - Audio Phase A: pure 440 Hz sine tone.
;
;   Flow:
;     1. Init SDL with the audio subsystem.
;     2. Generate ~2 s of mono 32-bit float samples for a 440 Hz sine wave
;        directly into a PB memory block. Apply a short attack / release fade
;        so the start and end don't click.
;     3. Open an audio stream on the default playback device with our spec.
;     4. Push the whole buffer to the stream with PutAudioStreamData and call
;        FlushAudioStream so SDL doesn't wait for more data.
;     5. Resume the stream's device (streams open paused) and poll
;        GetAudioStreamQueued + AudioStreamDevicePaused until SDL has drained
;        the queue. Then exit cleanly.
;
;   Expected: you hear a steady "A4" tone for a couple of seconds. The console
;   window prints what driver SDL picked and what device played the tone.
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If OpenConsole() = 0
    MessageRequester("Pure_SDL3", "Failed to open console")
    End
EndIf

If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    PrintN("Failed to load SDL3.dll") : Input() : End
EndIf
If Not SDL3::Init(SDL3::#SDL_INIT_AUDIO)
    PrintN("SDL_Init failed: " + SDL3::GetError()) : Input() : End
EndIf

PrintN("Audio driver: " + SDL3::GetCurrentAudioDriver())

; --- Enumerate playback devices for visibility (optional, just nice to see).
Define DevCount.l = 0
Define *DevIDs = SDL3::GetAudioPlaybackDevices(@DevCount)
If *DevIDs And DevCount > 0
    PrintN("Playback devices (" + Str(DevCount) + "):")
    Define i
    For i = 0 To DevCount - 1
        Define ID.l = PeekL(*DevIDs + i * 4)        ; SDL_AudioDeviceID is Uint32
        PrintN("  [" + Str(i) + "] " + SDL3::GetAudioDeviceName(ID))
    Next
    SDL3::FreeMem(*DevIDs)
EndIf
PrintN("Default playback: " + Chr(34) + SDL3::GetAudioDeviceName(SDL3::#SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK) + Chr(34))

; --- Build the audio spec we want.
Define Spec.SDL3::SDL_AudioSpec
Spec\format   = SDL3::#SDL_AUDIO_F32          ; 32-bit float, native endian (LE on Windows)
Spec\channels = 1                              ; mono
Spec\freq     = 48000                          ; 48 kHz

; --- Open the stream on the system default device.
Define *Stream = SDL3::OpenAudioDeviceStream(SDL3::#SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, @Spec, 0, 0)
If *Stream = 0
    PrintN("OpenAudioDeviceStream failed: " + SDL3::GetError())
    SDL3::Quit() : SDL3::UnloadLibrary() : Input() : End
EndIf
PrintN("Bound to device: " + Chr(34) + SDL3::GetAudioDeviceName(SDL3::GetAudioStreamDevice(*Stream)) + Chr(34))

; --- Generate 2 seconds of mono float samples at 440 Hz.
Define Duration.f   = 2.0
Define SampleCount  = Int(Spec\freq * Duration)
Define ByteCount    = SampleCount * 4           ; float = 4 bytes
Define *Audio       = AllocateMemory(ByteCount)
If *Audio = 0
    PrintN("AllocateMemory failed")
    SDL3::DestroyAudioStream(*Stream) : SDL3::Quit() : SDL3::UnloadLibrary() : Input() : End
EndIf

Define Freq.f        = 440.0                    ; A4
Define TwoPi.f       = 2.0 * #PI
Define AttackSamps.f = Spec\freq / 100.0        ; ~10 ms fade in
Define ReleaseSamps.f = Spec\freq / 50.0        ; ~20 ms fade out
Define i2
For i2 = 0 To SampleCount - 1
    Define Sample.f = 0.25 * Sin(TwoPi * Freq * i2 / Spec\freq)
    ; envelope: linear attack, linear release
    If i2 < AttackSamps
        Sample = Sample * (i2 / AttackSamps)
    ElseIf i2 > SampleCount - ReleaseSamps
        Define Tail.f = SampleCount - i2
        Sample = Sample * (Tail / ReleaseSamps)
    EndIf
    PokeF(*Audio + i2 * 4, Sample)
Next

; --- Push samples + start playback.
If Not SDL3::PutAudioStreamData(*Stream, *Audio, ByteCount)
    PrintN("PutAudioStreamData failed: " + SDL3::GetError())
EndIf
SDL3::FlushAudioStream(*Stream)

If Not SDL3::ResumeAudioStreamDevice(*Stream)
    PrintN("ResumeAudioStreamDevice failed: " + SDL3::GetError())
EndIf

PrintN("Playing " + StrF(Duration, 2) + " s of " + StrF(Freq, 0) + " Hz sine wave...")

; --- Wait until SDL has drained the queue, then exit.
Repeat
    Delay(50)
    Define Queued.l = SDL3::GetAudioStreamQueued(*Stream)
Until Queued = 0
; Give the device a brief moment to actually finish playing the last samples.
Delay(150)

PrintN("Done.")

SDL3::DestroyAudioStream(*Stream)
FreeMemory(*Audio)
SDL3::Quit()
SDL3::UnloadLibrary()
CloseConsole()
