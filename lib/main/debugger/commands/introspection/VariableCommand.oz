local
  proc {DisplayOptions}
    {DisplayFrame "Variable command options" [
      "<identity> state" "display the state of the specified variable"
      "TODO <identity> candidates" "display the candidates of the specified variable"
      "TODO <identity> pendings" "display the pendings of the specified variable"
    ]}
  end
  
  proc {DisplayState Id Variable}
    case Variable of variable(
      id: Id
      kindId: KindId
      generationId: GenerationId
      type: Type
      isBound: IsBound
      isNeeded: IsNeeded
      candidates: Candidates
      pendings: Pendings
      value: Value
    ) then
      {DisplayFrame "Variable state" [
        "Id" Id
        "Kind Id" KindId
        "Generation Id" GenerationId

        "Type" Type

        "Is bound" {Bool.toString IsBound $}
        "Is needed" {Bool.toString IsNeeded $}

        "Candidates count" {List.length Candidates $}
        "Candidates" {ListToString Candidates $}
        "Pendings count" {List.length Candidates $}
        "Pendings" {ListToString Pendings $}

        "Value" {Atom.toString Value $}
      ]}
    end
  end

  proc {DisplayThreads Id Variable ThreadIds Arguments}
    Conditions = {ExtractConditions Arguments $}
  in
    {DisplayCSV
      [
        "Id      " "KindId  " "GenerationId" % Ids
        "Priority" % Importance
        "Runnable" "Terminated" "Dead " "Preempted" "Preemptible" % State
        flexible("Abstraction")
      ]
      ThreadIds
      proc {$ ThreadId ?State}
        Thread = {Boot_Introspection.getThread ThreadId $}
      in
        State = {Boot_Introspection.getThreadState Thread $}
      end
      proc {$ State ?Result} Result = {CheckConditions Conditions State $} end
      proc {$ State ?Result}
        case State of state(
          id: Id
          kindId: KindId
          generationId: GenerationId

          abstraction: Abstraction
          priority: Priority

          runnable: Runnable
          terminated: Terminated
          dead: Dead
          preempted: Preempted
          preemptible: Preemptible
        ) then
          Result = [
            {Int.toString Id $}
            {Int.toString KindId $}
            {Int.toString GenerationId $}

            {Atom.toString Priority $}

            {Bool.toString Runnable $}
            {Bool.toString Terminated $}
            {Bool.toString Dead $}
            {Bool.toString Preempted $}
            {Bool.toString Preemptible $}

            {Atom.toString Abstraction $}
          ]
        end
      end}
  end

  proc {HandleOption Id Variable Arguments}
    case Arguments of nil then
      {DisplayOptions}
    [] Argument|NextArguments then
      case Argument of "help" then
        {DisplayOptions}
      [] "state" then
        {DisplayState Id Variable}
      [] "candidates" then
        {DisplayThreads Id Variable Variable.candidates NextArguments}
      [] "pendings" then
        {DisplayThreads Id Variable Variable.pendings NextArguments}
      else
        {PrintInvalidOptionError Argument}
      end
    end
  end
in
  case Arguments of nil then
    {DisplayOptions}
  [] Argument|NextArguments then
    case Argument of "help" then
      {DisplayOptions}
    else
      Id = {ExtractIdentity Argument $}
    in
      if Id == none then
        {PrintInvalidIdError Argument}
      else
        Variable = {Boot_Introspection.getVariable Id $}
      in
        if Variable == none then
          {PrintVariableNotFoundError Id}
        else
          {HandleOption Id Variable NextArguments}
          skip
        end
      end
    end
  end
end