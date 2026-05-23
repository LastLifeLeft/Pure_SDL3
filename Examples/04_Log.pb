; ---------------------------------------------------------------------------
;   Smoke test #4 - Log API.
;   Exercises priority filtering, the convenience LogXxx helpers, the
;   varargs-defeating '%s' trick, and a custom output handler.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

; --- Custom output handler -------------------------------------------------
; SDL_LogOutputFunction: (void *userdata, int category, SDL_LogPriority priority, const char *message)
Global HandlerCallCount = 0
Global HandlerLastCategory.l = -1
Global HandlerLastPriority.l = -1
Global HandlerLastMessage.s
Global HandlerLastUserData.i

ProcedureC OnLogOutput(*UserData, Category.l, Priority.l, *Message)
    HandlerCallCount + 1
    HandlerLastCategory  = Category
    HandlerLastPriority  = Priority
    HandlerLastUserData  = *UserData
    HandlerLastMessage   = PeekS(*Message, -1, #PB_UTF8)
EndProcedure


If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        Input()
        End
    EndIf

    PrintN("--- Default priorities ---")
    PrintN("APPLICATION default: " + Str(SDL3::GetLogPriority(SDL3::#SDL_LOG_CATEGORY_APPLICATION)) + " (expect 4 = INFO)")
    PrintN("RENDER default:      " + Str(SDL3::GetLogPriority(SDL3::#SDL_LOG_CATEGORY_RENDER)) + " (expect 6 = ERROR)")
    PrintN("TEST default:        " + Str(SDL3::GetLogPriority(SDL3::#SDL_LOG_CATEGORY_TEST)) + " (expect 2 = VERBOSE)")

    PrintN("")
    PrintN("--- SetLogPriority(APPLICATION, TRACE) ---")
    SDL3::SetLogPriority(SDL3::#SDL_LOG_CATEGORY_APPLICATION, SDL3::#SDL_LOG_PRIORITY_TRACE)
    PrintN("APPLICATION now:     " + Str(SDL3::GetLogPriority(SDL3::#SDL_LOG_CATEGORY_APPLICATION)) + " (expect 1 = TRACE)")

    PrintN("")
    PrintN("--- Install custom output handler ---")
    Define Sentinel = $DEAD
    SDL3::SetLogOutputFunction(@OnLogOutput(), Sentinel)

    ; Counter starts fresh; each call should bump it by 1.
    HandlerCallCount = 0

    SDL3::LogApp("hello from LogApp")
    PrintN("After LogApp:        count=" + Str(HandlerCallCount) + " priority=" + Str(HandlerLastPriority) +
           " (expect count=1 priority=4=INFO)")
    PrintN("  message:           " + HandlerLastMessage)
    PrintN("  userdata:          " + Hex(HandlerLastUserData) + " (expect " + Hex(Sentinel) + ")")
    PrintN("  category:          " + Str(HandlerLastCategory) + " (expect 0 = APPLICATION)")

    ; VIDEO defaults to ERROR threshold - bump it to VERBOSE so WARN gets through
    SDL3::SetLogPriority(SDL3::#SDL_LOG_CATEGORY_VIDEO, SDL3::#SDL_LOG_PRIORITY_VERBOSE)
    SDL3::LogWarn(SDL3::#SDL_LOG_CATEGORY_VIDEO, "video warning")
    PrintN("After LogWarn(VIDEO): count=" + Str(HandlerCallCount) + " priority=" + Str(HandlerLastPriority) +
           " category=" + Str(HandlerLastCategory) + " (expect count=2 priority=5=WARN category=5=VIDEO)")
    PrintN("  message:           " + HandlerLastMessage)

    SDL3::LogError(SDL3::#SDL_LOG_CATEGORY_AUDIO, "audio error with %d in it")
    PrintN("After LogError:      count=" + Str(HandlerCallCount) + " (expect 3)")
    PrintN("  message:           " + HandlerLastMessage + " (expect %d to print literally)")

    PrintN("")
    PrintN("--- Priority filtering ---")
    ; Drop APPLICATION back to ERROR; TRACE messages should be filtered out
    SDL3::SetLogPriority(SDL3::#SDL_LOG_CATEGORY_APPLICATION, SDL3::#SDL_LOG_PRIORITY_ERROR)
    HandlerCallCount = 0
    SDL3::LogTrace(SDL3::#SDL_LOG_CATEGORY_APPLICATION, "this trace should be filtered")
    SDL3::LogDebug(SDL3::#SDL_LOG_CATEGORY_APPLICATION, "this debug should be filtered")
    SDL3::LogInfo(SDL3::#SDL_LOG_CATEGORY_APPLICATION, "this info should be filtered")
    SDL3::LogWarn(SDL3::#SDL_LOG_CATEGORY_APPLICATION, "this warn should be filtered")
    SDL3::LogError(SDL3::#SDL_LOG_CATEGORY_APPLICATION, "this ERROR should pass through")
    SDL3::LogCritical(SDL3::#SDL_LOG_CATEGORY_APPLICATION, "this CRITICAL should pass through")
    PrintN("Calls after 6 log lines at APPLICATION/ERROR threshold: " + Str(HandlerCallCount) + " (expect 2)")

    PrintN("")
    PrintN("--- SetLogPriorities (all categories at once) ---")
    SDL3::SetLogPriorities(SDL3::#SDL_LOG_PRIORITY_VERBOSE)
    PrintN("VIDEO now:           " + Str(SDL3::GetLogPriority(SDL3::#SDL_LOG_CATEGORY_VIDEO)) + " (expect 2 = VERBOSE)")
    PrintN("AUDIO now:           " + Str(SDL3::GetLogPriority(SDL3::#SDL_LOG_CATEGORY_AUDIO)) + " (expect 2 = VERBOSE)")

    PrintN("")
    PrintN("--- Restore default handler & priorities ---")
    Define *DefaultHandler = SDL3::GetDefaultLogOutputFunction()
    PrintN("Default handler ptr: " + Hex(*DefaultHandler) + " (expect non-zero)")
    SDL3::SetLogOutputFunction(*DefaultHandler, 0)
    SDL3::ResetLogPriorities()
    PrintN("APPLICATION restored: " + Str(SDL3::GetLogPriority(SDL3::#SDL_LOG_CATEGORY_APPLICATION)) + " (expect 4 = INFO)")

    PrintN("")
    PrintN("--- Output via default handler (should appear below) ---")
    SDL3::LogApp("This line is emitted by SDL's default log handler.")

    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
