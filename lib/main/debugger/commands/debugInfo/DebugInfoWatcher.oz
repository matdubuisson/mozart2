proc {LookForNames TrackedNames ?Found}
  VariablesMap = {Boot_DebugInfoManager.getVariables $}

  proc {CheckMatch Name OtherNames ?Result}
    case OtherNames of nil then Result = false
    [] OtherName|NextOtherNames then
      if Name.index == OtherName.abstractionIndex andthen Name.name == OtherName.name then
        Result = true
      else {CheckMatch Name NextOtherNames Result} end
    end
  end

  proc {FindName Flag Name ?NewFlag}
    proc {FindMatchingNames ObjectId Flag OtherNames ?NewFlag}
      Found = {CheckMatch Name OtherNames $}
    in
      if Found then
        {PrintInfo "Found name '"#Name.name#"' with index "#Name.index#
          " associated to id "#ObjectId}
      end

      NewFlag = Flag orelse Found
    end

    Found
  in
    Found = {Record.foldLInd VariablesMap FindMatchingNames false $}
    NewFlag = Flag orelse Found
  end
in
  Found = {List.foldL TrackedNames FindName false $}
end