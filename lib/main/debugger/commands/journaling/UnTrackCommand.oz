local
  proc {DisplayOptions}
    {DisplayFrame "Untrack command options" [
      "runnable <ruleIndex>" "add a new tracking rule detecting some runnables/threads activities"
      "variable <ruleIndex>" "add a new tracking rule detecting some variables activities"
    ]}
  end

  proc {DisplayParameters}
    {DisplayFrame "Untrack parameters" [
      "<ruleIndex>" "the index of the rule to delete for the specified type and category"
    ]}
  end

  proc {HandleCase Type Arguments}
    case Arguments of nil then
      {DisplayParameters}
    [] Argument|NextArguments then
      case Argument of "help" then
        {DisplayParameters}
      else
        Index = {ExtractIndex Argument $}
      in
        if Index \= none then
          {Boot_EventManager.untrack Type Index}
        end
      end
    end
  end
in
  case Arguments of nil then
    {DisplayOptions}
  [] Argument|NextArguments then
    case Argument of "help" then
      {DisplayOptions}
    [] "runnable" then
      {HandleCase runnable NextArguments}
    [] "variable" then
      {HandleCase variable NextArguments}
    else
      {PrintUnexpectedOptionError Argument}
    end
  end
end