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

#ifndef MOZART_VMEVENTMANAGER_DECL_H
#define MOZART_VMEVENTMANAGER_DECL_H

#include <cstdlib>

#include "core-forward-decl.hh"
#include "identity-decl.hh"

#include "runnable-decl.hh"
#include "store-decl.hh"

namespace mozart {

class OzListBuilder;

////////////////////////////////
// VirtualMachineEventManager //
////////////////////////////////

class VirtualMachineEventManager {
public:
  VirtualMachineEventManager(VM vm) : vm(vm), trackingTriggered(false) {}

public:
  using IdsVector = std::vector<Id>;

  static inline
  UnstableNode buildIdsVector(VM vm, const IdsVector& vector);

public:
  struct Tracking {
  protected:
    Tracking(Id authorId, IdsVector victimIds) :
      authorId(authorId), victimIds(victimIds) {}

  protected:
    bool isSimilar(const Tracking& other) {
      return authorId == other.authorId;
    }

  public:
    inline
    void merge(const Tracking& other);

  public:
    Id authorId;
    IdsVector victimIds;
  };

  /**
   * Note tracking rules could be composed as for example
   * Runnable vectors where there is one vector for each type of event
   * making event lighter (minus one announce to store) and faster to
   * filter based on the announce.
   * 
   * However tracking rules are hand written and will be probably less
   * numberous compared to events thus the iteration of the tracking vector
   * should be quite short.
   */
  using TrackingVector = std::vector<Tracking>;

private:
  inline
  Runnable* getCurrentThread();

  static inline
  bool contains(const IdsVector& idsVector, Id id);

  /** ================ Runnable events ================ */
public:
  enum RunnableAnnounce {
    Created,
    Updated,
    Collected,
    Scheduled,
    Unscheduled,
    Rescheduled,
    Calling
  };

  static inline
  UnstableNode buildRunnableAnnounce(VM vm, RunnableAnnounce announce);

  struct RunnableEvent {
    explicit RunnableEvent(Runnable* author, Runnable* runnable) :
      author(author), runnable(runnable) {}

    explicit RunnableEvent(Id id) : id(id) {}
    
    union {
      struct {
        Runnable* author;
        Runnable* runnable;
      };

      struct {
        Id id;
      };
    };
  };

  static inline
  UnstableNode buildRunnableEvent(VM vm,
    const RunnableEvent& event, RunnableAnnounce announce);

  using RunnableEventsVector = std::vector<RunnableEvent>;

  static inline
  UnstableNode buildRunnableEventsVector(VM vm,
    const RunnableEventsVector& vector, RunnableAnnounce announce);

  struct RunnableEventsVectors {
    RunnableEventsVector created;
    RunnableEventsVector updated;
    RunnableEventsVector collected; // When event is read, the collected thread state has been destroyed
    RunnableEventsVector scheduled;
    RunnableEventsVector unscheduled;
    RunnableEventsVector rescheduled;
    RunnableEventsVector calling;

    void clear() {
      created.clear();
      updated.clear();
      collected.clear();
      scheduled.clear();
      unscheduled.clear();
      rescheduled.clear();
      calling.clear();
    }
  };

  static inline
  UnstableNode buildRunnableEventsVectors(VM vm,
    const RunnableEventsVectors& vectors);

public:
  void announceRunnable(Runnable* runnable, RunnableAnnounce announce) {
    if (getCurrentThread() != nullptr && getCurrentThread()->getPriority() == tpSystem) return;

    RunnableEvent info = RunnableEvent(getCurrentThread(), runnable);

    detectTriggeredRunnableTracking(info, announce);

    switch (announce) {
      case Created:
        runnableEventsVectors.created.push_back(RunnableEvent(getCurrentThread(), runnable));
        break;
      case Updated:
        runnableEventsVectors.updated.push_back(RunnableEvent(getCurrentThread(), runnable));
        break;
      case Collected:
        runnableEventsVectors.collected.push_back(RunnableEvent(getCurrentThread(), runnable));
        break;
      case Scheduled:
        runnableEventsVectors.scheduled.push_back(RunnableEvent(getCurrentThread(), runnable));
        break;
      case Unscheduled:
        runnableEventsVectors.unscheduled.push_back(RunnableEvent(getCurrentThread(), runnable));
        break;
      case Rescheduled:
        runnableEventsVectors.rescheduled.push_back(RunnableEvent(getCurrentThread(), runnable));
        break;
      case Calling:
        runnableEventsVectors.calling.push_back(RunnableEvent(getCurrentThread(), runnable));
        break;
      default: assert(false);
    }
  }

  RunnableEventsVector& getRunnables(RunnableAnnounce announce) {
    switch (announce) {
      case Created:
        return runnableEventsVectors.created;
      case Updated:
        return runnableEventsVectors.updated;
      case Collected:
        return runnableEventsVectors.collected;
      case Scheduled:
        return runnableEventsVectors.scheduled;
      case Unscheduled:
        return runnableEventsVectors.unscheduled;
      case Rescheduled:
        return runnableEventsVectors.rescheduled;
      case Calling:
        return runnableEventsVectors.calling;
      default: assert(false); return getRunnables(Created);
    }
  }

  bool empty(RunnableAnnounce announce) {
    return getRunnables(announce).empty();
  }

private:
  RunnableEventsVectors runnableEventsVectors;

  /** ================ Runnable tracks ================ */
public:
  struct RunnableTracking : public Tracking {
    explicit RunnableTracking(size_t authorId,
      IdsVector victimIds, RunnableAnnounce announce) :
      Tracking(authorId, victimIds),
      announce(announce) {}

    bool isSimilar(RunnableTracking& track) {
      return authorId == track.authorId && announce == track.announce;
    }

    RunnableAnnounce announce;
  };

  static inline
  UnstableNode buildRunnableTrack(VM vm, const RunnableTracking& track, Id index);

  using RunnableTrackingVector = std::vector<RunnableTracking>;

  static inline
  UnstableNode buildRunnableTracks(VM vm, const RunnableTrackingVector& vector);

private:
  inline
  bool matchTracking(const RunnableTracking& tracking, const RunnableEvent& event);

  inline
  void detectTriggeredRunnableTracking(const RunnableEvent& event, RunnableAnnounce announce) {
    for (RunnableTracking tracking : runnableTrackingVector) {
      if (tracking.announce == announce && matchTracking(tracking, event)) {
        trackingTriggered = true;
        break;
      }
    }
  }

  inline
  void detectTriggeredRunnableTracking(const RunnableTracking& tracking) {
    for (const RunnableEvent event : getRunnables(tracking.announce)) {
      if (matchTracking(tracking, event)) {
        trackingTriggered = true;
        break;
      }
    }
  }

public:
  void track(RunnableTracking tracking) {
    for (RunnableTracking& track : runnableTrackingVector) {
      if (track.isSimilar(tracking)) {
        track.merge(tracking);
        return;
      }
    }

    runnableTrackingVector.push_back(tracking);
  }

  void untrackRunnable(Id index) {
    if (index < runnableTrackingVector.size()) {
      runnableTrackingVector.erase(
        runnableTrackingVector.begin() + index
      );
    }
  }

private:
  RunnableTrackingVector runnableTrackingVector;

  /** ================ Variable events ================ */
public:
  enum VariableAnnounce {
    VCreated,
    VCollected,
    Needed,
    Waited,
    Bound
  };

  static inline
  UnstableNode buildVariableAnnounce(VM vm, VariableAnnounce announce);

  template<class V>
  struct VariableEvent {
    explicit VariableEvent(Runnable* author, V* v) :
      author(author), variable(v) {}

    explicit VariableEvent(Id id) : id(id) {}
    
    union {
      struct {
        Runnable* author;
        V* variable;
      };

      struct {
        Id id;
      };
    };
  };

  template<class V>
  static inline
  UnstableNode buildVariableEvent(VM vm,
    const VariableEvent<V>& event, VariableAnnounce announce);

  template<class V>
  using VariableEventsVector = std::vector<VariableEvent<V>>;

  template<class V>
  static inline
  UnstableNode buildVariableEventsVector(VM vm,
    const VariableEventsVector<V>& vector, VariableAnnounce announce);

  template<class V>
  struct VariableEventsVectors {
    VariableEventsVector<V> created;
    VariableEventsVector<V> collected;
    VariableEventsVector<V> needed;
    VariableEventsVector<V> bound;
    VariableEventsVector<V> waited;

    void clear() {
      created.clear();
      collected.clear();
      needed.clear();
      bound.clear();
      waited.clear();
    }
  };

  template<class V>
  static inline
  UnstableNode buildVariableEventsVectors(VM vm,
    const VariableEventsVectors<V>& vectors);

private:
  template<class V>
  inline
  VariableEventsVectors<V>& getVariableEventsVectors() {
    if constexpr (std::is_same_v<V, Variable>)
      return variableEventsVectors;
    else
      return readOnlyVariableEventsVectors;
  }

public:
  template<class V>
  inline
  void announceVariable(V* variable, VariableAnnounce announce) {
    if (getCurrentThread() != nullptr && getCurrentThread()->getPriority() == tpSystem) return;

    VariableEventsVectors<V>& vectors = getVariableEventsVectors<V>();

    detectTriggeredVariableTracking(VariableEvent<V>(getCurrentThread(), variable), announce);

    switch (announce) {
      case VCreated:
        vectors.created.push_back(VariableEvent<V>(getCurrentThread(), variable));
        break;
      case VCollected:
        vectors.collected.push_back(VariableEvent<V>(getCurrentThread(), variable));
        break;
      case Needed:
        vectors.needed.push_back(VariableEvent<V>(getCurrentThread(), variable));
        break;
      case Bound:
        vectors.bound.push_back(VariableEvent<V>(getCurrentThread(), variable));
        break;
      case Waited:
        vectors.waited.push_back(VariableEvent<V>(getCurrentThread(), variable));
        break;
    }
  }

private:
  template<typename V>
  VariableEventsVector<V>& getVariables(VariableEventsVectors<V>& vectors, VariableAnnounce announce) {
    switch (announce) {
      case VCreated:
        return vectors.created;
      case VCollected:
        return vectors.collected;
      case Needed:
        return vectors.needed;
      case Bound:
        return vectors.bound;
      case Waited:
        return vectors.waited;
      default: assert(false); return vectors.created;
    }
  }

public:
  template<typename V>
  VariableEventsVector<V>& getVariables(VariableAnnounce announce) {
    return getVariables<V>(getVariableEventsVectors<V>(), announce);
  }

  template<typename V>
  bool empty(VariableAnnounce announce) {
    return getVariables<V>(announce).empty();
  }

  bool empty(VariableAnnounce announce) {
    return empty<Variable>(announce)
      && empty<ReadOnlyVariable>(announce);
  }

private:
  VariableEventsVectors<Variable> variableEventsVectors;
  VariableEventsVectors<ReadOnlyVariable> readOnlyVariableEventsVectors;

  /** ================ Variable tracks ================ */
public:
  struct VariableTracking : public Tracking {
    explicit VariableTracking(Id authorId,
      IdsVector victimIds, VariableAnnounce announce) :
      Tracking(authorId, victimIds),
      announce(announce) {}

    bool isSimilar(VariableTracking& track) {
      return authorId == track.authorId && announce == track.announce;
    }

    VariableAnnounce announce;
  };

  static inline
  UnstableNode buildVariableTrack(VM vm, const VariableTracking& track, Id index);

  using VariableTrackingVector = std::vector<VariableTracking>;

  static inline
  UnstableNode buildVariableTracks(VM vm, const VariableTrackingVector& vector);

private:
  template<class V>
  inline
  bool matchTracking(const VariableTracking& tracking, const VariableEvent<V>& event);

  template<class V>
  inline
  void detectTriggeredVariableTracking(const VariableEvent<V>& event, VariableAnnounce announce) {
    for (VariableTracking tracking : variableTrackingVector) {
      if (tracking.announce == announce && matchTracking(tracking, event)) {
        trackingTriggered = true;
        break;
      }
    }
  }

  template<class V>
  inline
  void detectTriggeredVariableTracking(VariableTracking& tracking,
    VariableEventsVector<V>& vector, VariableAnnounce announce) {
    for (VariableEvent<V> event : vector) {
      if (matchTracking(tracking, event)) {
        trackingTriggered = true;
        break;
      }
    }
  }

  template<class V>
  inline
  void detectTriggeredVariableTracking(VariableTracking& tracking,
    VariableEventsVectors<V>& vectors) {
    switch (tracking.announce) {
      case VCreated:
        detectTriggeredVariableTracking<V>(tracking, vectors.created, VCreated);
        break;
      case VCollected:
        detectTriggeredVariableTracking<V>(tracking, vectors.collected, VCollected);
        break;
      case Needed:
        detectTriggeredVariableTracking<V>(tracking, vectors.needed, Needed);
        break;
      case Waited:
        detectTriggeredVariableTracking<V>(tracking, vectors.waited, Waited);
        break;
      case Bound:
        detectTriggeredVariableTracking<V>(tracking, vectors.bound, Bound);
        break;
    }
  }

  template<class V>
  inline
  void detectTriggeredVariableTracking(VariableTracking& tracking) {
    VariableEventsVectors<V> vectors = getVariableEventsVectors<V>();
    detectTriggeredVariableTracking<V>(tracking, vectors);
  }


  inline
  void detectTriggeredVariableTracking(VariableTracking& tracking) {
    detectTriggeredVariableTracking<Variable>(tracking);
    detectTriggeredVariableTracking<ReadOnlyVariable>(tracking);
  }

public:
  void track(VariableTracking tracking) {
    for (VariableTracking& track : variableTrackingVector) {
      if (track.isSimilar(tracking)) {
        track.merge(tracking);
        return;
      }
    }

    variableTrackingVector.push_back(tracking);
  }

  void untrackVariable(Id index) {
    if (index < variableTrackingVector.size()) {
      variableTrackingVector.erase(
        variableTrackingVector.begin() + index
      );
    }
  }

private:
  VariableTrackingVector variableTrackingVector;  

  /** ================ Other ================ */
public:
  static inline
  UnstableNode buildEventsJournal(VM vm, const VirtualMachineEventManager& eventManager);

private:
  static inline
  void addRunnableEvents(VM vm, OzListBuilder& builder,
    const RunnableEventsVector& vector, RunnableAnnounce announce);

  template<class V>
  static inline
  void addVariableEvents(VM vm, OzListBuilder& builder,
    const VariableEventsVector<V>& vector, VariableAnnounce announce);

public:
  static inline
  UnstableNode buildEventsJournalAsList(VM vm, const VirtualMachineEventManager& eventManager);

  static inline
  UnstableNode buildTracks(VM vm, const VirtualMachineEventManager& eventManager);

  bool isTrackingTriggered() {
    return trackingTriggered;
  }

  void clearEvents() {
    trackingTriggered = false;
    runnableEventsVectors.clear();
    variableEventsVectors.clear();
    readOnlyVariableEventsVectors.clear();
  }

private:
  VM vm;
  bool trackingTriggered;
};

}

#endif // MOZART_VMEVENTMANAGER_DECL_H
