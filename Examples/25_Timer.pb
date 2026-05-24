; ---------------------------------------------------------------------------
;   Smoke test #25 - Timer (SDL_timer.h): high-res clocks + frame pacing.
;
;   Three things in one demo:
;     1. Print the system's performance counter resolution + show that
;        GetTicksNS / GetPerformanceCounter resolve sub-millisecond, unlike
;        PB's ElapsedMilliseconds.
;     2. Schedule a callback timer with AddTimer that fires every 250 ms.
;        It runs on SDL's timer thread - shared state lives in globals.
;     3. Run a 60-FPS frame loop for 5 seconds, using DelayPrecise to fill
;        the remainder of each frame's budget. Report actual min/avg/max
;        frame times to prove the pacing is tight.
;
;   Needs --thread because of the timer callback.
; ---------------------------------------------------------------------------

EnableExplicit

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

If OpenConsole() = 0 : MessageRequester("Pure_SDL3", "Failed to open console") : End : EndIf


; --- State shared between main thread and timer thread -------------------
Global TimerFireCount.l = 0


; --- Timer callback: SDLCALL, returns the next interval (0 = stop). ------
ProcedureC.l TickCallback(*UserData, TimerID.l, Interval.l)
    TimerFireCount + 1
    PrintN(">>> timer fired (#" + Str(TimerFireCount) + ") at " + Str(SDL3::GetTicks()) + " ms")
    ProcedureReturn Interval        ; reschedule with the same interval
EndProcedure


If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
    PrintN("Failed to load SDL3.dll") : Input() : End
EndIf
; Timer in SDL3 doesn't require an init flag, but we still need *something*
; initialised for the library to be usable. SDL_INIT_AUDIO is harmless here.
If Not SDL3::Init(SDL3::#SDL_INIT_AUDIO)
    PrintN("SDL_Init failed: " + SDL3::GetError()) : Input() : End
EndIf


; --- 1) Clock resolution ------------------------------------------------
Define PerfFreq.q = SDL3::GetPerformanceFrequency()
Define NsPerTick.d = 1000000000.0 / PerfFreq
PrintN("Performance counter: " + Str(PerfFreq) + " ticks/s  (~" + StrD(NsPerTick, 2) + " ns per tick)")
PrintN("GetTicks   = " + Str(SDL3::GetTicks()) + " ms")
PrintN("GetTicksNS = " + Str(SDL3::GetTicksNS()) + " ns")
PrintN("PerfCount  = " + Str(SDL3::GetPerformanceCounter()))


; --- 2) Kick off a callback timer ---------------------------------------
Define TimerID.l = SDL3::AddTimer(250, @TickCallback(), 0)
If TimerID = 0
    PrintN("AddTimer failed: " + SDL3::GetError()) : Input() : End
EndIf
PrintN("Started 250ms timer (id " + Str(TimerID) + ")")
PrintN("")


; --- 3) 60 FPS paced loop for 5 seconds ---------------------------------
Define TargetFPS.l       = 60
Define FrameBudgetNs.q   = 1000000000 / TargetFPS    ; = 16,666,666 ns
Define LoopDurationNs.q  = 5 * 1000000000            ; 5 seconds

Define StartNs.q     = SDL3::GetTicksNS()
Define LastReportNs.q = StartNs
Define FrameCount.l  = 0

; Rolling per-second stats
Define MinNs.q = 9223372036854775807
Define MaxNs.q = 0
Define SumNs.q = 0
Define FramesThisSecond.l = 0

PrintN("Frame pacing test - target " + Str(TargetFPS) + " FPS:")

Repeat
    Define FrameStartNs.q = SDL3::GetTicksNS()

    ; --- simulated frame work --- (Sin/Cos a few hundred times to burn some real cycles)
    Define WorkAccum.d = 0.0
    Define i
    For i = 0 To 500
        WorkAccum = WorkAccum + Sin(i * 0.1) * Cos(i * 0.07)
    Next
    ; the loop's result is "used" by being written somewhere so the optimiser can't drop it
    PokeD(@WorkAccum, WorkAccum)

    Define WorkDoneNs.q = SDL3::GetTicksNS() - FrameStartNs
    If WorkDoneNs < FrameBudgetNs
        SDL3::DelayPrecise(FrameBudgetNs - WorkDoneNs)
    EndIf

    Define FrameTotalNs.q = SDL3::GetTicksNS() - FrameStartNs
    FrameCount + 1
    FramesThisSecond + 1
    SumNs + FrameTotalNs
    If FrameTotalNs < MinNs : MinNs = FrameTotalNs : EndIf
    If FrameTotalNs > MaxNs : MaxNs = FrameTotalNs : EndIf

    Define NowNs.q = SDL3::GetTicksNS()
    If NowNs - LastReportNs >= 1000000000
        Define AvgNs.q = SumNs / FramesThisSecond
        PrintN("  [" + Str((NowNs - StartNs) / 1000000) + " ms]  frames=" + Str(FramesThisSecond) + "  min=" + StrF(MinNs / 1000000.0, 3) + " ms  avg=" + StrF(AvgNs / 1000000.0, 3) + " ms  max=" + StrF(MaxNs / 1000000.0, 3) + " ms")
        LastReportNs = NowNs
        MinNs = 9223372036854775807
        MaxNs = 0
        SumNs = 0
        FramesThisSecond = 0
    EndIf

Until SDL3::GetTicksNS() - StartNs >= LoopDurationNs

PrintN("")
PrintN("Total frames: " + Str(FrameCount) + " over " + StrF((SDL3::GetTicksNS() - StartNs) / 1000000000.0, 3) + " s")

If SDL3::RemoveTimer(TimerID)
    PrintN("Timer removed cleanly (fired " + Str(TimerFireCount) + " times).")
Else
    PrintN("RemoveTimer failed: " + SDL3::GetError())
EndIf

SDL3::Quit()
SDL3::UnloadLibrary()
CloseConsole()
