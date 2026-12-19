local
  proc {DisplayOptions}
    {DisplayFrame "Journal command without options" [
      "<condition>" "no arguments taken only an optional filtering condition"
    ]}
  end

  proc {DisplayJournal Arguments}
    Conditions = {ExtractConditions Arguments $}
  in
    if Conditions \= none then
      Journal = {Boot_EventManager.getEventsJournal $}
      Elements = [
        Journal.runnable.created
        Journal.runnable.collected
        Journal.runnable.updated
        Journal.runnable.scheduled
        Journal.runnable.unscheduled
        Journal.runnable.rescheduled
        Journal.runnable.calling
        
        Journal.variable.created
        Journal.variable.collected
        Journal.variable.needed
        Journal.variable.waited
        Journal.variable.bound

        Journal.readOnlyVariable.created
        Journal.readOnlyVariable.collected
        Journal.readOnlyVariable.needed
        Journal.readOnlyVariable.waited
        Journal.readOnlyVariable.bound
      ]
      JournalAsList = {AppendAll Elements $}
    in
      {DisplayCSV
        [
          "Type            " "Announce        "
          "Author Id" "Victim Id"
        ]
        JournalAsList
        proc {$ Event ?Result}
          Result = Event
        end
        proc {$ Event ?Result}
          Result = {CheckConditions Conditions Event $}
        end
        proc {$ Event ?Result}
          case Event of event(
            type: Type
            announce: Announce
            authorId: AuthorId
            victimId: VictimId
          ) then
            Result = [
              {Atom.toString Type $}
              {Atom.toString Announce $}
              case AuthorId of none then "none"
              else {Int.toString AuthorId $} end
              {Int.toString VictimId $}
            ]
          end
        end}
    end
  end
in
  case Arguments of nil then
    {DisplayJournal nil}
  [] "help"|_ then
    {DisplayOptions}
  else
    {DisplayJournal Arguments}
  end
end
