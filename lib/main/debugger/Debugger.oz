%%%
%%% Authors:
%%%   Mattéo Dubuisson 2026
%%%
%%% Contributors:
%%%   
%%%
%%% Copyright:
%%%   
%%%
%%% Last change:
%%%   $Date$ by $Author$
%%%   $Revision$
%%%
%%% This file is part of Mozart, an implementation
%%% of Oz 3
%%%    http://www.mozart-oz.org
%%%
%%% See the file "LICENSE" or
%%%    http://www.mozart-oz.org/LICENSE.html
%%% for information on usage and redistribution
%%% of this file, and for a DISCLAIMER OF ALL
%%% WARRANTIES.
%%%

functor

import
  Boot        at 'x-oz://boot/Boot'
  System
export
  Start
define
  Boot_Thread = {Boot.getInternal 'Thread'}
  Boot_System = {Boot.getInternal 'System'}
  Boot_Time = {Boot.getInternal 'Time'}
  Boot_Identity = {Boot.getInternal 'Identity'}
  Boot_Introspection = {Boot.getInternal 'Introspection'}
  Boot_EventManager = {Boot.getInternal 'EventManager'}
  Boot_DebugInfoManager = {Boot.getInternal 'DebugInfoManager'}
  Boot_Scheduler = {Boot.getInternal 'Scheduler'}

  TAB = "\t"
  TRYHELP = ", try help to get more details"

  proc {Loop PreemptionDone TrackedIds TrackedNames DebuggerGUIAgent}
    This = {Boot_Thread.this $}
    ThisId = {Boot_Thread.getId This $}

    ExecutionMode = {Boot_Scheduler.getExecutionMode $}
    IsTrackingTriggered = {Boot_EventManager.isTrackingTriggered $}

    % All printers to display runtime data, infos and errors
    \insert Utils

    \insert Printing

    \insert Extracting
    
    \insert Displaying

    \insert Reachability

    proc {PrintCompactedThread Thread}
      if {Boot_Scheduler.isGCDone $} then
        {PrintWarning "GC DONE"}
      end

      if {Boot_Scheduler.isGCReady $} then
        {PrintWarning "GC READY"}
      else
        case {Boot_Introspection.getThreadState Thread $} of state(
          id: Id
          kindId: KindId
          generationId: GenerationId

          abstraction: Abstraction
          abstractionId: AbstractionId
          priority: Priority

          runnable: _
          terminated: _
          dead: _
          preempted: _
          preemptible: Preemptible
        ) then
          {Print "[T:"#Id#" K:"#KindId#" G:"#GenerationId#"] "#Abstraction#"("#AbstractionId#") ("#Priority#")"}
          if {Not Preemptible $} then
            {Print "(non-preemptible)"}
          end
          {PrintLn ""}
        end
      end
    end

    proc {Preempt}
      % local
      %   NextThread = {Boot_Introspection.getNextScheduledThread false $}
      % in
      %   if NextThread == none then {PrintWarning "No remaining threads to execute"}
      %   else {PrintCompactedThread NextThread} end
      % end

      {Boot_Thread.preempt This}
    end

    proc {ProcessCommand ExecutionMode TrackedIds ?PreemptionDone ?NewTrackedIds ?NewTrackedNames}
      proc {DefaultReturn}
        PreemptionDone = false
        NewTrackedIds = TrackedIds
        NewTrackedNames = TrackedNames
      end

      proc {CommandReturn}
        {ProcessCommand ExecutionMode TrackedIds PreemptionDone NewTrackedIds NewTrackedNames}
      end

      proc {PreemptionReturn}
        {Preempt}
        PreemptionDone = true
        NewTrackedIds = TrackedIds
        NewTrackedNames = TrackedNames
      end

      proc {CustomReturn TrackedIds TrackedNames}
        PreemptionDone = false
        NewTrackedIds = TrackedIds
        NewTrackedNames = TrackedNames
      end

      proc {ContinueReturn Arguments}
        \insert ./commands/execution/ContinueCommand
      end
    in
      /*
        It ensures the debugger will not be preempted during its analysis
        and so risking to produce an inconsistent result. However it is
        responsible to release the VM often to let other threads
        enough running time
      */
      {PrintPrefix}
      
      local
        Input %= {Boot_System.inputVSLine $}
      in
        case DebuggerGUIAgent of none then
          Input = {Boot_System.inputVSLine $}
        else
          Input = {DebuggerGUIAgent input($)}
          {Wait Input}
          {PrintLn Input}
        end

        if Input == "" then % Considered as a continue
          case ExecutionMode of untilTrackingTriggered then
            {ContinueReturn nil}
          else
            {DefaultReturn}
          end
        else
          Inputs = {String.tokens Input 32 $}
          Command|Arguments = Inputs
        in
          % Everything concerning the introspection of the VM
          case Command of "this" then
            {PrintInfo "Debugger thread id: "#ThisId}
            {CommandReturn}
          [] "help" then
            \insert ./commands/HelpCommand
          [] "count" then
            \insert ./commands/introspection/CountCommand
            {CommandReturn}
          [] "vm" then
            \insert ./commands/introspection/VMCommand
            {CommandReturn}
          [] "thread" then
            \insert ./commands/introspection/ThreadCommand
            {CommandReturn}
          [] "threads" then
            \insert ./commands/introspection/ThreadsCommand
            {CommandReturn}
          [] "variable" then
            \insert ./commands/introspection/VariableCommand
            {CommandReturn}
          [] "variables" then
            \insert ./commands/introspection/VariablesCommand
            {CommandReturn}

          % Reachability analysis
          [] "graph" then
            \insert ./commands/reachability/GraphCommand
            {CommandReturn}

          % Journal and event management
          [] "journal" then
            \insert ./commands/journaling/JournalCommand
            {CommandReturn}
          [] "track" then
            \insert ./commands/journaling/TrackCommand
            {CommandReturn}
          [] "untrack" then
            \insert ./commands/journaling/UnTrackCommand
            {CommandReturn}
          [] "tracks" then
            \insert ./commands/journaling/TracksCommand
            {CommandReturn}

          % Debuginfo analysis
          [] "debuginfo" then
            \insert ./commands/debugInfo/DebugInfoCommand

          % Program execution control
          [] "run" then
            \insert ./commands/execution/RunCommand
          [] "reset" then
            \insert ./commands/execution/ResetCommand
            {DefaultReturn}
          [] "continue" then
            {ContinueReturn Arguments}
          
          % Everything concerning the control of the VM
          [] "gc" then
            \insert ./commands/GCCommand
            {CommandReturn}
          else
            {PrintError "Unknown command '"#Command#"'"#TRYHELP}
            {CommandReturn}
          end
        end
      end
    end

    proc {CommandReturn}
      NewTrackedIds
      NewTrackedNames
      PreemptionDone
    in
      {ProcessCommand ExecutionMode TrackedIds PreemptionDone NewTrackedIds NewTrackedNames}
      {Loop PreemptionDone NewTrackedIds NewTrackedNames DebuggerGUIAgent}
    end

    proc {DefaultReturn}
      {Preempt}
      {Loop true TrackedIds TrackedNames DebuggerGUIAgent}
    end

    proc {SystemReturn}
      {PrintLn "SYSTEM"}
      NewTrackedIds
      NewTrackedNames
      PreemptionDone
    in
      {ProcessCommand ExecutionMode TrackedIds PreemptionDone NewTrackedIds NewTrackedNames}
      {Preempt}
      {Loop PreemptionDone NewTrackedIds NewTrackedNames DebuggerGUIAgent}
    end
  in
    if {Boot_Thread.isPreemptible This $} == false then
      {Boot_Thread.setPreemptible This false}
    end

    if {Boot_Thread.getPriority This $} \= system then
      {Boot_Thread.setPriority This system}
    end

    % if DebuggerGUIAgent \= none then
    %   {Boot_Scheduler.setOnlySystemExecutionMode}
    % end

    % {Boot_System.printRepr ExecutionMode false true}

    local
      \insert ./commands/debugInfo/DebugInfoWatcher
    in
      if {LookForNames TrackedNames} then
        {Boot_Scheduler.reset}
        {CommandReturn}
      else
        case ExecutionMode of normal then {CommandReturn}
        [] onlySystem then {SystemReturn}
        [] limitedSchedules then {DefaultReturn}
        [] limitedOperations then {DefaultReturn}
        [] untilTrackingTriggered then
          if IsTrackingTriggered then
            {PrintWarning "Tracking triggered"}

            if PreemptionDone andthen TrackedIds \= nil then
              Lists = {Boot_Introspection.getLists TrackedIds $}
            in
              if Lists \= nil then
                {DisplayCSV
                  [
                    "Id        " "KindId    " "GenerationId"
                    "Owners                " flexible("List")
                  ]
                  Lists
                  proc {$ Entry ?Record} Record = Entry end
                  proc {$ Entry ?Result} Result = true end
                  proc {$ Lst ?Result}
                    case Lst of list(
                      id: Id
                      kindId: KindId
                      generationId: GenerationId
                      owners: Owners
                      list: List
                    ) then
                      Result = [
                        {Int.toString Id $}
                        {Int.toString KindId $}
                        {Int.toString GenerationId $}
                        {ListToString Owners $}
                        {StreamToString List $}
                      ]
                    end
                  end}
              else {PrintWarning "No lists matching watch list found"} end
            end

            {CommandReturn}
          else
            {DefaultReturn}
          end
        end
      end
    end
  end

  proc {Start DebuggerGUIAgent}
    thread
      This = {Boot_Thread.this $}
    in
      {Boot_Thread.setPreemptible This false}
      {Boot_Thread.setPriority This system}

      {Loop true nil nil DebuggerGUIAgent}
    end
  end
in
  skip
end























































