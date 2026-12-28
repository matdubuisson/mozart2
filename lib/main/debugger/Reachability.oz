local
  proc {GetRoots Keys Graph Filter ?Roots}
    proc {Aux Keys ?Roots}
      case Keys of nil then Roots = nil
      [] Key|NextKeys then
        if {Filter Key Graph $} then
          NewRoots
        in
          Roots = Key|NewRoots
          {Aux NextKeys NewRoots}
        else
          {Aux NextKeys Roots}
        end
      end
    end
  in
    {Aux Keys Roots}
  end

  proc {GetRunnableRoots Keys Graph ?Roots}
    {GetRoots Keys Graph
      proc {$ Key Graph ?Result}
        Result = Graph.threadsStatus.Key.runnable
      end
      Roots}
  end

  proc {GetUnRunnableRoots Keys Graph ?Roots}
    {GetRoots Keys Graph
      proc {$ Key Graph ?Result}
        Result = {Not Graph.threadsStatus.Key.runnable $}
      end
      Roots}
  end

  proc {InitQueue Roots AccumulatedCount ?QueueSize ?Queue QueueTail}
    case Roots of nil then
      QueueSize = AccumulatedCount
      Queue = QueueTail
    [] Key|NextRoots then
      NewQueue
    in
      Queue = pair(Key Key|nil)|NewQueue
      {InitQueue NextRoots (AccumulatedCount + 1)
        QueueSize NewQueue QueueTail}
    end
  end

  proc {GetNeighbors Key Path Graph ?Count ?HeadNeighbors TailNeighbors}
    proc {ForEachNeighbor LinkKey NeighborKeys
      ?NeighborsCount ?NeighborsHead NeighborsTail}

      proc {Aux NeighborKeys AccumulatedCount ?Neighbors}
        case NeighborKeys of nil then
          NeighborsCount = AccumulatedCount
          Neighbors = NeighborsTail
        [] NeighborKey|NextNeighborKeys then
          NewNeighbors
        in
          Neighbors = pair(NeighborKey NeighborKey|LinkKey|Path)|NewNeighbors
          {Aux NextNeighborKeys (AccumulatedCount + 1) ?NewNeighbors}
        end
      end
    in
      {Aux NeighborKeys 0 NeighborsHead}
    end

    proc {ForEachLink AccumulatedCount Links ?Neighbors}
      case Links of nil then
        Count = AccumulatedCount
        Neighbors = TailNeighbors
      [] LinkKey|NextLinks then
        NeighborKeys = Graph.variableToThreads.LinkKey
        NeighborsCount
        NewNeighbors
      in
        {ForEachNeighbor LinkKey NeighborKeys
          ?NeighborsCount ?Neighbors NewNeighbors}
        {ForEachLink (AccumulatedCount + NeighborsCount)
          NextLinks ?NewNeighbors}
      end
    end

    Links = Graph.threadToVariables.Key
  in
    {ForEachLink 0 Links HeadNeighbors}
  end
in
  proc {BFS Keys Graph ?FinalReachableKeys ?FinalUnReachableKeys}
    proc {Aux ReachableKeys Filter QueueSize Queue ?QueueTail ?FinalReachableKeys}
      if QueueSize == 0 then
        QueueTail = nil
        FinalReachableKeys = ReachableKeys
      elsecase Queue of pair(Key Path)|NextQueue then
        if {Value.hasFeature ReachableKeys Key $} orelse {Not {Filter Key $} $} then
          {Aux ReachableKeys Filter (QueueSize - 1) NextQueue ?QueueTail ?FinalReachableKeys}
        else
          NewReachableKeys = {Record.adjoin
            ReachableKeys
            paths(Key: Path)
            $}
          NewNeighborsCount
          NewQueueTail
        in
          {GetNeighbors Key Path Graph ?NewNeighborsCount ?QueueTail NewQueueTail}
          {Aux NewReachableKeys Filter (QueueSize - 1 + NewNeighborsCount)
            NextQueue ?NewQueueTail ?FinalReachableKeys}
        end
      end
    end
  in
    local
      Roots
      DefaultQueueSize
      DefaultQueue
      DefaultQueueTail
    in
      Roots = {GetRunnableRoots Keys Graph $}
      {InitQueue Roots 0 ?DefaultQueueSize ?DefaultQueue ?DefaultQueueTail}
      {Aux paths()
        proc {$ Key ?Result} Result = true end
        DefaultQueueSize DefaultQueue ?DefaultQueueTail ?FinalReachableKeys}
    end

    local
      Roots

      proc {ForEachRoot Roots UnReachableKeys ?FinalUnReachableKeys}
        case Roots of nil then
          FinalUnReachableKeys = UnReachableKeys
        [] Root|NextRoots then
          DefaultQueueSize
          DefaultQueue
          DefaultQueueTail
          TheseReachableKeys
        in
          {InitQueue [Root] 0 ?DefaultQueueSize ?DefaultQueue ?DefaultQueueTail}
          {Aux paths()
            proc {$ Key ?Result} Result = {Not {Value.hasFeature FinalReachableKeys Key $} $} end
            DefaultQueueSize DefaultQueue ?DefaultQueueTail ?TheseReachableKeys}

          local
            proc {Merge Keys AccumulatedPaths ?NewPaths}
              case Keys of nil then NewPaths = AccumulatedPaths
              [] Key|NextKeys then
                if {Not {Value.hasFeature AccumulatedPaths Key $} $}
                  orelse {List.length AccumulatedPaths.Key $} < {List.length TheseReachableKeys.Key $} then
                  {Merge NextKeys {Record.adjoinAt AccumulatedPaths Key TheseReachableKeys.Key $} ?NewPaths}
                else
                  {Merge NextKeys AccumulatedPaths ?NewPaths}
                end
              end
            end

            NewUnReachableKeys = {Merge
              {Record.arity TheseReachableKeys $}
              UnReachableKeys $}
          in
            {ForEachRoot NextRoots NewUnReachableKeys ?FinalUnReachableKeys}
          end
        end
      end
    in
      Roots = {GetUnRunnableRoots Keys Graph $}
      {ForEachRoot Roots paths() ?FinalUnReachableKeys}
    end
  end

  proc {PathToString Path ?String}
    proc {Aux Path AccumulatedString}
      case Path of [Id] then
        StringId = &t|{Int.toString Id $}
      in
        String = {List.append AccumulatedString StringId $}
      [] Id|LinkId|NextPath then
        StringId = &t|{Int.toString Id $}
        StringLinkId = {Int.toString LinkId $}
        Left = {List.append StringId "-(v" $}
        Right = {List.append StringLinkId ")->" $}
        NewAccumulatedString = {List.append
          AccumulatedString
          {List.append Left Right $}
          $}
      in
        {Aux NextPath NewAccumulatedString}
      end
    end
  in
    {Aux Path ""}
  end
end