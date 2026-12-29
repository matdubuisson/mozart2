local
  proc {DisplayOptions}
    {DisplayFrame "Graph command options" [
      "t2v" "display the bipartite dataflow graph from threads to variables"
      "v2t" "display the bipartite dataflow graph from variables to threads"
    ]}
  end

  %% By key or link or neighbor it means the unique id provided to threads or variables
  %% Key stands for source thread id, neighbor for destination thread id and link for a variable id
  %% linking two threads source and destination

  proc {DisplayGraphAux PrimaryGraph SecondaryGraph DisplayKey DisplayKeyValue}
    Keys = {Record.arity PrimaryGraph $}

    proc {ForEach Keys}
      case Keys of nil then skip
      [] Key|NextKeys then
        Values = PrimaryGraph.Key

        proc {ForEachEach Values}
          case Values of nil then skip
          [] Value|NextValues then
            KeysSubset = SecondaryGraph.Value
          in
            {DisplayKeyValue Key Value KeysSubset}
            {ForEachEach NextValues}
          end
        end
      in
        {DisplayKey Key}
        {ForEachEach Values}
        {ForEach NextKeys}
      end
    end
  in
    {ForEach Keys}
  end

  proc {DisplayGraph IsT2V}
    Graph = {Boot_Introspection.getReachabilityGraph $}
  in
    case Graph of graph(
      threadToVariables: T2VGraph
      threadsStatus: T2Status
      variableToThreads: V2TGraph
      variablesStatus: V2Status
    ) then
      if IsT2V then
        {DisplayGraphAux T2VGraph V2TGraph
          proc {$ Key}
            {Print "Thread "#Key}

            case T2Status.Key of state(
              id: _
              kindId: _
              generationId: _

              abstraction: Abstraction
              abstractionId: AbstractionId
              priority: _

              runnable: Runnable
              terminated: Terminated
              dead: Dead
              preempted: Preempted
              preemptible: Preemptible
            ) then
              {Print " "#Abstraction#"("#AbstractionId#")"}

              if Runnable then {Print " (runnable)"} end
              if Terminated then {Print " (terminated)"} end
              if Dead then {Print " (dead)"} end
              if Preempted then {Print " (preempted)"} end
              if Preemptible then {Print " (preemptible)"} end
            end
            
            {PrintLn ""}
          end
          proc {$ Key Value KeysSubset}
            {PrintLn TAB#"- Variable "#Value#": ["#
              {ListToString KeysSubset $}#"]"}
          end}
      else
        {DisplayGraphAux V2TGraph T2VGraph
          proc {$ Key}
            {Print "Variable "#Key}

            case V2Status.Key of state(
              isNeeded: IsNeeded
              isBound: IsBound
            ) then
              if IsNeeded then {Print " (needed)"} end
              if IsBound then {Print " (bound)"} end
            end

            {PrintLn ""}
          end
          proc {$ Key Value KeysSubset}
            {PrintLn TAB#"- Thread "#Value#": ["#
              {ListToString KeysSubset $}#"]"}
          end}
      end
    end
  end

  proc {DisplayReachability}
    Graph = {Boot_Introspection.getReachabilityGraph $}
    Keys = {Record.arity Graph.threadToVariables $}
    ReachableKeys
    UnReachableKeys

    
  in
    {BFS Keys Graph ReachableKeys UnReachableKeys}

    local
      proc {Display Title PathTitle Map}
        {PrintInfo Title}
        {DisplayCSV
          [
            "Id      " "Runnable" "AbstractionId" "Abstraction             "
            "RootId  " flexible(PathTitle)
          ]
          {Record.arity Map $}
          proc {$ Key ?Result} Result = Key end
          proc {$ Key ?Result} Result = true end
          proc {$ Key ?Result}
            case Graph.threadsStatus.Key of state(
              id: Id
              abstraction: Abstraction
              abstractionId: AbstractionId
              runnable: Runnable
              ...
            ) then
              Path = Map.Key
              Last = {List.last Path $}
            in
              Result = [
                {Int.toString Id $}
                {Bool.toString Runnable $}
                {Int.toString AbstractionId $}
                {Atom.toString Abstraction $}
                if Last == Id then "self"
                else {Int.toString Last $} end
                {PathToString Path $}
              ]
            end
          end}
      end
    in
      {Display "Reachable thread nodes" "Shortest path               "
        ReachableKeys}
      {Display "Unreachable thread nodes" "Longest path               "
        UnReachableKeys}
    end
  end
in
  case Arguments of nil then
    {DisplayOptions}
  [] Argument|NextArguments then
    case Argument of "help" then
      {DisplayOptions}
    [] "t2v" then
      {DisplayGraph true}
    [] "v2t" then
      {DisplayGraph false}
    [] "reachability" then
      {DisplayReachability}
    else
      {PrintUnexpectedOptionError Argument}
    end
  end
end