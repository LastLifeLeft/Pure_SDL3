; ---------------------------------------------------------------------------
;   Smoke test #6 - Assert API.
;   Installs a custom handler, manually triggers assertions via
;   SDL_ReportAssertion (we don't have the C SDL_assert macro in PB),
;   walks the linked-list report, and verifies reset clears it.
;
;   Note: the C SDL_assert/SDL_TriggerBreakpoint macros are compile-time
;   constructs and aren't reachable from PB. The runtime API (this file)
;   is everything PB can use.
; ---------------------------------------------------------------------------

IncludePath #PB_Compiler_FilePath + "../Modules"
IncludeFile "SDL3.pbi"

CompilerIf #PB_Compiler_32Bit
    CompilerError "32 bits isn't supported"
CompilerEndIf

; Allocate a stable UTF-8 buffer that outlives any call. SDL_ReportAssertion stores these
; pointers permanently in the AssertData record, so a temporary won't do.
Procedure.i AllocStableUtf8(Source.s)
    Protected ByteCount.l = StringByteLength(Source, #PB_UTF8) + 1
    Protected *Buffer = AllocateMemory(ByteCount)
    PokeS(*Buffer, Source, ByteCount, #PB_UTF8)
    ProcedureReturn *Buffer
EndProcedure

; --- Custom assertion handler ----------------------------------------------
; SDL_AssertionHandler: SDL_AssertState (*)(const SDL_AssertData *data, void *userdata)
Global HandlerCallCount = 0
Global HandlerLastUserData.i
Global HandlerLastCondition.s
Global HandlerLastFunction.s
Global HandlerLastFile.s
Global HandlerLastLine.l
Global HandlerLastTriggerCount.l

ProcedureC.l OnAssertion(*Data.SDL3::SDL_AssertData, *UserData)
    HandlerCallCount + 1
    HandlerLastUserData     = *UserData
    HandlerLastTriggerCount = *Data\trigger_count
    HandlerLastLine         = *Data\linenum
    If *Data\condition
        HandlerLastCondition = PeekS(*Data\condition, -1, #PB_UTF8)
    EndIf
    If *Data\function
        HandlerLastFunction = PeekS(*Data\function, -1, #PB_UTF8)
    EndIf
    If *Data\filename
        HandlerLastFile = PeekS(*Data\filename, -1, #PB_UTF8)
    EndIf
    ; Always tell SDL to continue (don't break/abort).
    ProcedureReturn SDL3::#SDL_ASSERTION_ALWAYS_IGNORE
EndProcedure


If OpenConsole()

    If Not SDL3::LoadLibrary(#PB_Compiler_FilePath + "../SDL3.dll")
        PrintN("Failed to load SDL3.dll")
        Input()
        End
    EndIf

    PrintN("--- Default handler pointer ---")
    Define *DefaultHandler = SDL3::GetDefaultAssertionHandler()
    PrintN("Default handler:     " + Hex(*DefaultHandler) + " (expect non-zero)")

    PrintN("")
    PrintN("--- Install custom handler ---")
    Define Sentinel = $A55E47
    SDL3::SetAssertionHandler(@OnAssertion(), Sentinel)

    ; Verify GetAssertionHandler returns our handler and our userdata.
    Define UserDataOut.i = 0
    Define *CurrentHandler = SDL3::GetAssertionHandler(@UserDataOut)
    PrintN("Get handler ptr:     " + Hex(*CurrentHandler) + " (expect = @OnAssertion = " + Hex(@OnAssertion()) + ")")
    PrintN("Get handler userdata: " + Hex(UserDataOut) + " (expect " + Hex(Sentinel) + ")")

    PrintN("")
    PrintN("--- Reset report so we start clean ---")
    SDL3::ResetAssertionReport()
    PrintN("Report head:         " + Str(SDL3::GetAssertionReport()) + " (expect 0)")

    PrintN("")
    PrintN("--- Trigger an assertion manually via ReportAssertion ---")
    ; SDL stores the condition/function/file pointers permanently in AssertData,
    ; so they must be UTF-8 cstr buffers that outlive every call & the eventual list-walk.
    Define AssertA.SDL3::SDL_AssertData
    AssertA\condition = AllocStableUtf8("x == 42")
    Define *FuncA = AllocStableUtf8("TestProcA")
    Define *FileA = AllocStableUtf8("06_Assert.pb")

    ; When a handler returns ALWAYS_IGNORE, SDL records data\always_ignore = 1
    ; and returns IGNORE (3) to the call site for THIS trigger.
    Define State.l = SDL3::ReportAssertion(@AssertA, *FuncA, *FileA, 12345)
    PrintN("ReportAssertion return: " + Str(State) + " (expect 3 = IGNORE; ALWAYS_IGNORE recorded on data\\always_ignore)")
    PrintN("Handler call count:     " + Str(HandlerCallCount) + " (expect 1)")
    PrintN("  userdata:             " + Hex(HandlerLastUserData) + " (expect " + Hex(Sentinel) + ")")
    PrintN("  condition:            " + HandlerLastCondition + " (expect 'x == 42')")
    PrintN("  function:             " + HandlerLastFunction + " (expect TestProcA)")
    PrintN("  file:                 " + HandlerLastFile + " (expect 06_Assert.pb)")
    PrintN("  line:                 " + Str(HandlerLastLine) + " (expect 12345)")
    PrintN("  trigger_count:        " + Str(HandlerLastTriggerCount) + " (expect 1)")

    PrintN("")
    PrintN("--- Trigger a SECOND assertion (different site) ---")
    Define AssertB.SDL3::SDL_AssertData
    AssertB\condition = AllocStableUtf8("ptr != NULL")
    Define *FuncB = AllocStableUtf8("TestProcB")
    Define *FileB = AllocStableUtf8("06_Assert.pb")
    SDL3::ReportAssertion(@AssertB, *FuncB, *FileB, 999)
    PrintN("Handler count:        " + Str(HandlerCallCount) + " (expect 2)")
    PrintN("  last condition:     " + HandlerLastCondition + " (expect 'ptr != NULL')")

    PrintN("")
    PrintN("--- Trigger AssertA again - trigger_count should bump ---")
    SDL3::ReportAssertion(@AssertA, *FuncA, *FileA, 12345)
    PrintN("AssertA trigger_count: " + Str(AssertA\trigger_count) + " (expect 2)")
    PrintN("AssertB trigger_count: " + Str(AssertB\trigger_count) + " (expect 1)")
    PrintN("AssertA always_ignore: " + Str(AssertA\always_ignore) + " (expect 1 - we returned ALWAYS_IGNORE)")

    PrintN("")
    PrintN("--- Walk the GetAssertionReport linked list ---")
    Define *Node.SDL3::SDL_AssertData = SDL3::GetAssertionReport()
    Define NodeCount = 0
    While *Node
        NodeCount + 1
        Define NCondition.s, NFunction.s, NFile.s
        If *Node\condition : NCondition = PeekS(*Node\condition, -1, #PB_UTF8) : EndIf
        If *Node\function : NFunction  = PeekS(*Node\function,  -1, #PB_UTF8) : EndIf
        If *Node\filename : NFile      = PeekS(*Node\filename,  -1, #PB_UTF8) : EndIf
        PrintN("  [" + Str(NodeCount) + "] count=" + Str(*Node\trigger_count) +
               " line=" + Str(*Node\linenum) + " in " + NFile + ":" + NFunction +
               "  condition=" + NCondition)
        *Node = *Node\next
    Wend
    PrintN("Total nodes in report: " + Str(NodeCount) + " (expect 2)")

    PrintN("")
    PrintN("--- ResetAssertionReport clears the list ---")
    SDL3::ResetAssertionReport()
    PrintN("Report head:           " + Str(SDL3::GetAssertionReport()) + " (expect 0)")
    PrintN("AssertA trigger_count: " + Str(AssertA\trigger_count) + " (expect 0 - reset zeroes it)")
    PrintN("AssertA always_ignore: " + Str(AssertA\always_ignore) + " (expect 0)")

    PrintN("")
    PrintN("--- Restore default handler ---")
    SDL3::SetAssertionHandler(*DefaultHandler, 0)
    *CurrentHandler = SDL3::GetAssertionHandler(@UserDataOut)
    PrintN("Handler now:           " + Hex(*CurrentHandler) + " (expect = default = " + Hex(*DefaultHandler) + ")")

    SDL3::UnloadLibrary()

    PrintN("")
    PrintN("Press Enter to exit.")
    Input()
    CloseConsole()
EndIf
