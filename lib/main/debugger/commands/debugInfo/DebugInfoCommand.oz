local
  proc {DisplayOptions}
    {DisplayFrame "DebugInfo command options" [
      "abstractions <condition>" "displaying procedure descriptions including procedure name and all parameters' names"
      "variables <condition>" "showing mapping of ids to list of source names"
      "track <index> <name>" "add a new single time breakpoint on a certain argument name of the specified procedure index"
      "tracks <condition>" "display all registered tracks on names"
    ]}
  end

  proc {DisplayAbstractions Conditions}
    AbstractionsMap = {Boot_DebugInfoManager.getAbstractions $}
    ObjectIds = {Record.arity AbstractionsMap $}
  in
    {DisplayCSV
      [
        "Id      " "Type    "
        flexible("Source Name                     ")
        flexible("Filename                        ")
        "Line    " "Column  "
        flexible("Parameters' Source Names")
      ]
      ObjectIds
      proc {$ ObjectId ?Tuple} Tuple = ObjectId#AbstractionsMap.ObjectId end
      proc {$ Tuple ?Result}
        case Tuple of ObjectId#(Head|Tail) then
          Value = {Record.adjoin Head value(id: ObjectId) $}
        in
          Result = {CheckConditions Conditions Value $}
        end
      end
      proc {$ Tuple ?Result}
        case Tuple of ObjectId#(Head|Tail) then
          case Head of sourceName(
            type: Type
            name: Name
            filename: Filename
            line: Line
            column: Column
          ) then
            Result = [
              {Int.toString ObjectId $}
              {Atom.toString Type $}
              {Atom.toString Name $}
              {Atom.toString Filename $}
              {Int.toString Line $}
              {Int.toString Column $}

              {List.foldL Tail
                proc {$ AccumulatedString SourceName ?Result}
                  Name = {Atom.toString SourceName.name $}
                in
                  if AccumulatedString == "" then Result = Name
                  else
                    SubString = {List.append AccumulatedString ", " $}
                  in
                    Result = {List.append SubString Name $}
                  end
                end
                "" $}
            ]
          end
        end
      end}
  end

  proc {DisplayVariables Conditions}
    VariablesMap = {Boot_DebugInfoManager.getVariables $}
    VariableIds = {Record.arity VariablesMap $}

    proc {ForEachSourceName VariableId SourceNames End ?NewSourceNames}
      case SourceNames of nil then NewSourceNames = End
      [] SourceName|NextSourceNames then
        NewSourceName = {Record.adjoin SourceName sourceName(id: VariableId) $}
        NextNewSourceNames
      in
        NewSourceNames = NewSourceName|NextNewSourceNames
        {ForEachSourceName VariableId NextSourceNames End NextNewSourceNames}
      end
    end

    proc {ForEachId VariableIds ?SourceNames}
      case VariableIds of nil then SourceNames = nil
      [] VariableId|NextVariableIds then
        NewSourceNames
      in
        {ForEachSourceName VariableId VariablesMap.VariableId
          NewSourceNames SourceNames}
        {ForEachId NextVariableIds NewSourceNames}
      end
    end

    SourceNames = {ForEachId VariableIds $}
  in
    {DisplayCSV
      [
        "Index   "
        "Id      " "KindId  " "GenerationId"
        
        "Type    "
        flexible("Source Name                     ")
        flexible("Filename                        ")
        "Line    " "Column  "
      ]
      SourceNames
      proc {$ Value ?Result} Result = Value end
      proc {$ Value ?Result}
        Result = {CheckConditions Conditions Value $}
      end
      proc {$ Value ?Result}
        case Value of sourceName(
          abstractionIndex: AbstractionIndex

          id: Id
          kindId: KindId
          generationId: GenerationId

          type: Type
          name: Name
          filename: Filename
          line: Line
          column: Column
        ) then
          Result = [
            {Int.toString AbstractionIndex $}

            {Int.toString Id $}
            {Int.toString KindId $}
            {Int.toString GenerationId $}

            {Atom.toString Type $}
            {Atom.toString Name $}
            {Atom.toString Filename $}
            {Int.toString Line $}
            {Int.toString Column $}
          ]
        end
      end}
  end

  proc {DisplayResolved Arguments}
    Name
    Ids
  in
    case Arguments of [N] then
      Name = {ExtractInput atom N none $}

      if Name == none then
        {PrintError "Provided name "#Name#" is not a string"}
        Ids = nil
      else
        Ids = {Boot_DebugInfoManager.resolveName Name $}
      end
    [] [N F L C] then
      Filename = {ExtractInput atom F none $}
      Line = {ExtractInput int L none $}
      Column = {ExtractInput int C none $}
    in
      Name = {ExtractInput atom N none $}

      if Name == none then
        {PrintError "Provided name "#Name#" is not a string"}
        Ids = nil
      elseif Filename == none then
        {PrintError "Provided filename "#Filename#" is not a string"}
        Ids = nil
      elseif Line == none then
        {PrintError "Provided line "#Line#" is not a string"}
        Ids = nil
      elseif Column == none then
        {PrintError "Provided column "#Column#" is not a string"}
        Ids = nil
      else
        Ids = {Boot_DebugInfoManager.resolveCompleteName Name Filename Line Column $}
      end
    end

    if Name \= none then
      if Ids == nil then {PrintInfo "Name "#Name#" has no associated ids"}
      else
        {PrintInfo "Name "#Name#" is associated to these ids: "#{ListToString Ids $}}
      end
    end
  end

  proc {DisplayTrackOptions}
    {DisplayFrame "DebugInfo track arguments" [
      "<index> <name>" "add a new single time breakpoint on a certain argument name of the specified procedure index"
    ]}
  end

  proc {HandleTrack Arguments}
    case Arguments of I|Name|_ then
      Index = {ExtractInput int I none $}
    in
      if Index == none then
        {PrintError "The provided index '"#I#"' is not an integer"}
        {DefaultReturn}
      else
        NewTrackedNames = track(index:Index name:{String.toAtom Name $})|TrackedNames
      in
        {CustomReturn TrackedIds NewTrackedNames}
      end
    else
      {DisplayTrackOptions}
      {DefaultReturn}
    end
  end
  
  proc {HandleUntrack Arguments}
    proc {Remove TrackedNames RemovedIndex RemovedName ?NewTrackedNames}
      case TrackedNames of nil then NewTrackedNames = nil
      [] TrackedName|NextTrackedNames then
        case TrackedName of track(
          index: Index
          name: Name
        ) then
          if Index == RemovedIndex andthen Name == RemovedName then
            NewTrackedNames = NextTrackedNames
          else
            NewTrackedNames = TrackedName|{Remove
              NextTrackedNames RemovedIndex RemovedName $}
          end
        end
      end
    end
  in
    case Arguments of "all"|_ then
      {CustomReturn TrackedIds nil}
    [] I|N|_ then
      Index = {ExtractInput int I none $}
    in
      if Index == none then
        {PrintError "The provided index '"#I#"' is not an integer"}
        {DefaultReturn}
      else
        Name = {String.toAtom N $}
        NewTrackedNames = {Remove TrackedNames Index Name $}
      in
        {CustomReturn TrackedIds NewTrackedNames}
      end
    else
      {DisplayTrackOptions}
      {DefaultReturn}
    end
  end

  proc {DisplayTracks Conditions}
    {DisplayCSV
      [
        "Index   " flexible("Name        ")
      ]
      TrackedNames
      proc {$ Track ?Result} Result = Track end
      proc {$ Track ?Result} Result = {CheckConditions Conditions Track $} end
      proc {$ Track ?Result}
        case Track of track(index:Index name:Name) then
          Result = [
            {Int.toString Index $}
            {Atom.toString Name $}
          ]
        end
      end}
  end
in
  case Arguments of nil then
    {DisplayOptions}
    {CommandReturn}
  [] Argument|NextArguments then
    case Argument of "help" then
      {DisplayOptions}
      {CommandReturn}
    [] "abstractions" then
      Conditions = {ExtractConditions NextArguments $}
    in
      if Conditions \= none then
        {DisplayAbstractions Conditions}
      end

      {CommandReturn}
    [] "variables" then
      Conditions = {ExtractConditions NextArguments $}
    in
      if Conditions \= none then
        {DisplayVariables Conditions}
      end

      {CommandReturn}
    [] "resolve" then
      N = {List.length NextArguments $}
    in
      if N \= 1 andthen N \= 4 then
        {DisplayOptions}
      elseif N == 1 then
        {DisplayResolved NextArguments}
      end

      {DefaultReturn}
    [] "track" then
      {HandleTrack NextArguments}
    [] "untrack" then
      {HandleUntrack NextArguments}
    [] "tracks" then
      Conditions = {ExtractConditions NextArguments $}
    in
      if Conditions \= none then
        {DisplayTracks Conditions}
      end

      {CommandReturn}
    else
      {PrintUnexpectedOptionError Argument}
      {CommandReturn}
    end
  end
end