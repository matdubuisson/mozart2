// Copyright © 2011, Université catholique de Louvain
// All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// *  Redistributions of source code must retain the above copyright notice,
//    this list of conditions and the following disclaimer.
// *  Redistributions in binary form must reproduce the above copyright notice,
//    this list of conditions and the following disclaimer in the documentation
//    and/or other materials provided with the distribution.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
// ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
// LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
// CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
// SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
// INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
// CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
// ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
// POSSIBILITY OF SUCH DAMAGE.

#ifndef MOZART_VMDEBUGINFOMANAGER_H
#define MOZART_VMDEBUGINFOMANAGER_H

#include "mozartcore.hh"
#include "buildsupport.hh"

#ifndef MOZART_GENERATOR

namespace mozart {

UnstableNode DebugInfoManager::buildSourceName(VM vm, const SourceName& name) {
  return buildRecord(vm,
    buildArity(vm,
      "sourceName",
      "column",
      "filename",
      "line",
      "name",
      "type"
    ),
    mozart::build(vm, name.column),
    mozart::build(vm, name.filename.c_str()),
    mozart::build(vm, name.line),
    mozart::build(vm, name.name.c_str()),
    name.type == Proc ? mozart::build(vm, "proc") :
      name.type == Fun ? mozart::build(vm, "fun") : mozart::build(vm, "lazyFun")
  );
}

UnstableNode DebugInfoManager::buildIdentifiedSourceName(VM vm, const IdentifiedSourceName& name) {
  return buildRecord(vm,
    buildArity(vm,
      "sourceName",
      "abstractionIndex",
      "column",
      "filename",
      "generationId",
      "kindId",
      "line",
      "name",
      "type"
    ),
    mozart::build(vm, name.abstractionIndex),
    mozart::build(vm, name.column),
    mozart::build(vm, name.filename.c_str()),
    mozart::build(vm, name.group.generationId),
    mozart::build(vm, name.group.kindId),
    mozart::build(vm, name.line),
    mozart::build(vm, name.name.c_str()),
    name.type == Proc ? mozart::build(vm, "proc") :
      name.type == Fun ? mozart::build(vm, "fun") :
      name.type == LazyFun ? mozart::build(vm, "lazyFun") :
      mozart::build(vm, "arg")
  );
}

UnstableNode DebugInfoManager::buildThreadSourceNames(VM vm, const ThreadSourceNames& tsns) {
  return buildVector(vm, tsns.variablesMapsStack);
}

template<class Value>
UnstableNode DebugInfoManager::build(VM vm, Value value) {
  if constexpr (std::is_same_v<Value, SourceName>)
    return buildSourceName(vm, value);
  else if constexpr (std::is_same_v<Value, IdentifiedSourceName>)
    return buildIdentifiedSourceName(vm, value);
  else if constexpr (std::is_same_v<Value, ThreadSourceNames>)
    return buildThreadSourceNames(vm, value);
  else
    return mozart::build(vm, value);
}

void DebugInfoManager::insertStack(Id threadId) {
  tsnm.insert({threadId, ThreadSourceNames()});
  pushMap(threadId);
}

void DebugInfoManager::removeStack(Id threadId) {
  if (tsnm.contains(threadId))
    tsnm.erase(threadId);
}

size_t DebugInfoManager::getStackSize(Id threadId) {
  if (tsnm.contains(threadId))
    return tsnm.at(threadId).variablesMapsStack.size();
  else return 0;
}

void DebugInfoManager::pushMap(Id threadId) {
  assert(tsnm.contains(threadId));
  tsnm.at(threadId).variablesMapsStack.push_back(IdentifiedSourceNamesMap());
}

void DebugInfoManager::popMap(Id threadId) {
  assert(tsnm.contains(threadId));
  tsnm.at(threadId).variablesMapsStack.pop_back();
}

void DebugInfoManager::signalSourceName(VM vm, Id threadId, Type type,
  StableNode& name, StableNode& filename, size_t line, size_t column, size_t index) {
  if (!enabled) return;

  assert(tsnm.contains(threadId));

  atom_t atomName = AtomLike(name).getValue(vm);
  atom_t atomFilename = AtomLike(filename).getValue(vm);

  ThreadSourceNames& tsn = tsnm.at(threadId);
  SourceNames& currentNames = tsn.currentNames;

  // Sometimes Mozart procedures can be inlined but the debug info is still present
  // and so must be ignored to not interfere with the next definition
  if (type != Arg) {
    tsn.currentIndex = index;
    currentNames.clear();
  }

  currentNames.push_back(
    SourceName(type, atomName, atomFilename, line, column));
}

void DebugInfoManager::signalAbstraction(VM vm, Id threadId, UnstableNode& abstraction) {
  if (!enabled) return;

  assert(tsnm.contains(threadId));

  ThreadSourceNames& tsn = tsnm.at(threadId);
  size_t abstractionIndex = tsn.currentIndex;
  SourceNames& names = tsn.currentNames;

  if (!names.empty()) {
    TypedRichNode<Abstraction> trnAbstraction = RichNode(abstraction).as<Abstraction>();
    trnAbstraction.setIndex(vm, abstractionIndex);

    if (abstractionsMap.contains(abstractionIndex))
      abstractionsMap.at(abstractionIndex) = names;
    else
      abstractionsMap.insert({abstractionIndex, SourceNames(names)});

    tsn.currentIndex = SIZE_MAX;
    names.clear();
  }
}

void DebugInfoManager::attachSourceName(Id threadId, Id objectId, Id objectKindId, Id objectGenerationId,
  size_t abstractionIndex, SourceName name) {
  if (!enabled) return;

  assert(tsnm.contains(threadId));
  
  SourceNamesMapsStack& stack = tsnm.at(threadId).variablesMapsStack;
  assert(!stack.empty());
  
  IdentifiedSourceNamesMap& map = stack.back();
  if (!map.contains(objectId))
    map.insert({objectId, IdentifiedSourceNames()});
  map.at(objectId).push_back(IdentifiedSourceName(name, abstractionIndex,
    GroupIdentity(objectKindId, objectGenerationId)));
}

void DebugInfoManager::attachSourceNames(VM vm, Id threadId, StableNode*& abstraction, ProgramCounter& PC, XRegArray*& xregs) {
  if (!enabled) return;

  if (!RichNode(*abstraction).is<Abstraction>()) return;

  size_t abstractionIndex = RichNode(*abstraction).as<Abstraction>().getIndex(vm);
  
  if (containsAbstractionSourceNames(threadId, abstractionIndex)) {
    const SourceNames& names = getAbstractionSourceNames(threadId, abstractionIndex);
    
    for (size_t i = 1; i < names.size(); i++) {
      // #define XPC(offset) (*xregs)[PC[offset]]
      #define XPC(offset) (*xregs)[offset]

      UnstableNode& node = XPC(i - 1);

      Identifiable identifiable = Identifiable(node);
      if (identifiable.is(vm)) {
        size_t kindId = SIZE_MAX, generationId = 0;

        AdvancedIdentifiable advancedIdentifiable = AdvancedIdentifiable(node);
        if (advancedIdentifiable.is(vm)) {
          kindId = advancedIdentifiable.getKindId(vm);
          generationId = advancedIdentifiable.getGenerationId(vm);
        }

        attachSourceName(threadId,
          identifiable.getId(vm),
          kindId, generationId,
          abstractionIndex, names[i]);
      }

      #undef XPC
    }
  }
}

const DebugInfoManager::IdentifiedSourceNames DebugInfoManager::getSourceNames(Id threadId, Id objectId) {
  assert(tsnm.contains(threadId));
  IdentifiedSourceNames names;
  SourceNamesMapsStack& stack = tsnm.at(threadId).variablesMapsStack;

  for (const IdentifiedSourceNamesMap& map : stack) {
    if (map.contains(objectId)) {
      const IdentifiedSourceNames& otherNames = map.at(objectId);
      names.insert(names.begin(), otherNames.begin(), otherNames.end());
    }
  }

  return names;
}

const DebugInfoManager::IdentifiedSourceNamesMap DebugInfoManager::getVariables() {
  IdentifiedSourceNamesMap map;

  for (auto iter = tsnm.begin(); iter != tsnm.end(); ++iter) {
    Id threadId = iter->first;
    const SourceNamesMapsStack& stack = iter->second.variablesMapsStack;
    
    for (const IdentifiedSourceNamesMap& variablesMap : stack) {
      for (auto subiter = variablesMap.begin(); subiter != variablesMap.end(); ++subiter) {
        Id variableId = subiter->first;

        if (!map.contains(variableId)) {
          map.insert({variableId, subiter->second});
        }
      }
    }
  }

  return map;
}

bool DebugInfoManager::containsAbstractionSourceNames(Id threadId, Id objectId) {
  if (!enabled) return false;
  return abstractionsMap.contains(objectId);
}

const DebugInfoManager::SourceNames& DebugInfoManager::getAbstractionSourceNames(Id threadId, Id objectId) {
  assert(abstractionsMap.contains(objectId));
  return abstractionsMap.at(objectId);
}

const DebugInfoManager::SourceNamesMap& DebugInfoManager::getAbstractions() {
  return abstractionsMap;
}

DebugInfoManager::Vector<Id> DebugInfoManager::resoleName(const atom_t& name) {
  Vector<Id> vector;
  std::string stringName = std::string(name.contents());
  
  for (auto iter = tsnm.begin(); iter != tsnm.end(); ++iter) {
    Id threadId = iter->first;
    const SourceNamesMapsStack& stack = iter->second.variablesMapsStack;
    
    for (const IdentifiedSourceNamesMap& variablesMap : stack) {
      for (auto subiter = variablesMap.begin(); subiter != variablesMap.end(); ++subiter) {
        Id variableId = subiter->first;
        const IdentifiedSourceNames& sourceNames = subiter->second;

        for (const IdentifiedSourceName& sourceName : sourceNames) {
          if (stringName == sourceName.name) {
            vector.push_back(variableId);
            break;
          }
        }
      }
    }
  }

  return vector;
}

DebugInfoManager::Vector<Id> DebugInfoManager::resoleName(const atom_t& name, const atom_t& filename,
  const size_t line, const size_t column) {
  Vector<Id> vector;
  std::string stringName = std::string(name.contents());
  std::string stringFilename = std::string(filename.contents());
  
  for (auto iter = tsnm.begin(); iter != tsnm.end(); ++iter) {
    Id threadId = iter->first;
    const SourceNamesMapsStack& stack = iter->second.variablesMapsStack;
    
    for (const IdentifiedSourceNamesMap& variablesMap : stack) {
      for (auto subiter = variablesMap.begin(); subiter != variablesMap.end(); ++subiter) {
        Id variableId = subiter->first;
        const IdentifiedSourceNames& sourceNames = subiter->second;

        for (const IdentifiedSourceName& sourceName : sourceNames) {
          if (stringName == sourceName.name && stringFilename == sourceName.filename
            && line == sourceName.line && column == sourceName.column) {
            vector.push_back(variableId);
            break;
          }
        }
      }
    }
  }

  return vector;
}

}

#endif // MOZART_GENERATOR

#endif // MOZART_VMDEBUGINFOMANAGER_H
