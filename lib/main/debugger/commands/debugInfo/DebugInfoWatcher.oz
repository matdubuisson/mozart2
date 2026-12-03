proc {LookForNames TrackedNames}
  VariablesMap = {Boot_DebugInfoManager.getVariables $}

  proc {CheckMatch Name OtherNames ?Result}
    case OtherNames of nil then Result = false
    [] OtherName|NextOtherNames then
      if Name.index == OtherName.abstractionIndex andthen Name.name == OtherName.name then
        Result = true
      else {CheckMatch Name NextOtherNames Result} end
    end
  end

  proc {FindName Name}
    proc {FindMatchingNames ObjectId OtherNames}
      Found = {CheckMatch Name OtherNames $}
    in
      if Found then
        {PrintInfo "Found name '"#Name.name#"' with index "#Name.index#
          " associated to id "#ObjectId}
      end
    end
  in
    {Record.forAllInd VariablesMap FindMatchingNames}
  end
in
  {List.forAll TrackedNames FindName}
end