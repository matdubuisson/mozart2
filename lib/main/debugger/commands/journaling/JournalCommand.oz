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
      JournalAsList = {Boot_EventManager.getEventsJournalAsList $}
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
