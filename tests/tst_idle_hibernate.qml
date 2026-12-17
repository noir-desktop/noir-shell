import QtQuick
import QtTest
import "../shell/lib/idleHibernate.js" as IdleHibernate

TestCase {
  id: testCase
  name: "IdleHibernateLogic"

  function test_parse_can_hibernate() {
    verify(IdleHibernate.parseCanHibernate('{"type":"s","data":["yes"]}'));
    verify(!IdleHibernate.parseCanHibernate('{"type":"s","data":["no"]}'));
    verify(!IdleHibernate.parseCanHibernate('{"type":"s","data":["challenge"]}'));
    verify(!IdleHibernate.parseCanHibernate('{"type":"s","data":["yes","extra"]}'));
    verify(!IdleHibernate.parseCanHibernate('{"type":"i","data":[1]}'));
    verify(!IdleHibernate.parseCanHibernate('not json'));
    verify(!IdleHibernate.parseCanHibernate(''));
  }

  function test_parse_has_lock_observer() {
    const validReply = JSON.stringify({
      type: "a(ssssuu)",
      data: [[
        ["sleep", "code", "Cleanup", "delay", 1000, 123],
        ["sleep", "noir-lock", "Lock the session before suspend", "delay", 1000, 2327]
      ]]
    });
    verify(IdleHibernate.parseHasLockObserver(validReply, 1000));
    verify(!IdleHibernate.parseHasLockObserver(validReply, 1001));

    const wrongMode = JSON.stringify({
      type: "a(ssssuu)",
      data: [[["sleep", "noir-lock", "Lock", "block", 1000, 2327]]]
    });
    verify(!IdleHibernate.parseHasLockObserver(wrongMode, 1000));

    const wrongWhat = JSON.stringify({
      type: "a(ssssuu)",
      data: [[["idle", "noir-lock", "Lock", "delay", 1000, 2327]]]
    });
    verify(!IdleHibernate.parseHasLockObserver(wrongWhat, 1000));

    const wrongType = JSON.stringify({ type: "s", data: ["noir-lock"] });
    verify(!IdleHibernate.parseHasLockObserver(wrongType, 1000));
    verify(!IdleHibernate.parseHasLockObserver("invalid", 1000));
  }

  function test_happy_path_single_request_per_interval() {
    const state = IdleHibernate.createState();
    IdleHibernate.reconfigure(state, { enabled: true, delayMinutes: 30, nowMs: 0 });

    const r1 = IdleHibernate.onIdleChanged(state, true, 30 * 60000);
    compare(r1.action, "check_can_hibernate");

    // Duplicate idle notification in same interval does nothing.
    const rDup = IdleHibernate.onIdleChanged(state, true, 31 * 60000);
    compare(rDup.action, "none");

    const r2 = IdleHibernate.onCanHibernateResult(state, r1.intervalId, 0, '{"type":"s","data":["yes"]}');
    compare(r2.action, "check_observer");

    const obsReply = JSON.stringify({
      type: "a(ssssuu)",
      data: [[["sleep", "noir-lock", "Lock", "delay", 1000, 42]]]
    });
    const r3 = IdleHibernate.onObserverResult(state, r2.intervalId, 0, obsReply, 1000);
    compare(r3.action, "request_hibernate");
    verify(state.inFlight);

    // While Hibernate is in flight, even if activity + new idle occurs, no overlap.
    IdleHibernate.onIdleChanged(state, false, 32 * 60000);
    const rOverlap = IdleHibernate.onIdleChanged(state, true, 65 * 60000);
    compare(rOverlap.action, "none");

    const rDone = IdleHibernate.onHibernateResult(state, r3.intervalId, 0);
    compare(rDone.action, "succeeded");
    verify(!state.inFlight);
  }

  function test_disabled_or_activity_cancels_pending_preflight() {
    const state = IdleHibernate.createState();
    IdleHibernate.reconfigure(state, { enabled: true, delayMinutes: 10, nowMs: 0 });

    const r1 = IdleHibernate.onIdleChanged(state, true, 10 * 60000);
    compare(r1.action, "check_can_hibernate");

    // Activity occurs before CanHibernate returns.
    const rAct = IdleHibernate.onIdleChanged(state, false, 10 * 60000 + 500);
    compare(rAct.action, "cancel_deadline");

    const rStale = IdleHibernate.onCanHibernateResult(state, r1.intervalId, 0, '{"type":"s","data":["yes"]}');
    compare(rStale.action, "none");
    verify(!state.inFlight);

    // New idle interval starts, then disabled before observer returns.
    const r2 = IdleHibernate.onIdleChanged(state, true, 25 * 60000);
    compare(r2.action, "check_can_hibernate");
    const r3 = IdleHibernate.onCanHibernateResult(state, r2.intervalId, 0, '{"type":"s","data":["yes"]}');
    compare(r3.action, "check_observer");

    IdleHibernate.reconfigure(state, { enabled: false, delayMinutes: 10, nowMs: 25 * 60000 + 100 });
    const obsReply = JSON.stringify({
      type: "a(ssssuu)",
      data: [[["sleep", "noir-lock", "Lock", "delay", 1000, 42]]]
    });
    const rStaleObs = IdleHibernate.onObserverResult(state, r3.intervalId, 0, obsReply, 1000);
    compare(rStaleObs.action, "none");
    verify(!state.inFlight);
  }

  function test_credited_idle_time_waits_for_full_interval() {
    const state = IdleHibernate.createState();
    IdleHibernate.reconfigure(state, { enabled: true, delayMinutes: 5, nowMs: 100000 });

    // Compositor credits earlier idle time and fires after only 1 minute.
    const r1 = IdleHibernate.onIdleChanged(state, true, 160000);
    compare(r1.action, "schedule_deadline");
    compare(r1.delayMs, 4 * 60000);

    // If activity happens before deadline, deadline is cancelled and expired callback is ignored.
    IdleHibernate.onIdleChanged(state, false, 200000);
    const rCancelled = IdleHibernate.onDeadlineExpired(state, r1.intervalId, 400000);
    compare(rCancelled.action, "none");

    // Re-idle after activity: armedAtMs was 100000, now 500000 (>= 5 min), fires immediately.
    const r2 = IdleHibernate.onIdleChanged(state, true, 500000);
    compare(r2.action, "check_can_hibernate");
  }

  function test_failures_report_once_and_wait_for_next_interval() {
    const state = IdleHibernate.createState();
    IdleHibernate.reconfigure(state, { enabled: true, delayMinutes: 1, nowMs: 0 });

    // Capability failure
    const r1 = IdleHibernate.onIdleChanged(state, true, 60000);
    const f1 = IdleHibernate.onCanHibernateResult(state, r1.intervalId, 0, '{"type":"s","data":["no"]}');
    compare(f1.action, "report_failure");
    compare(f1.kind, "capability");

    // Same interval does not retry.
    compare(IdleHibernate.onIdleChanged(state, true, 120000).action, "none");

    // Next interval: observer failure
    IdleHibernate.onIdleChanged(state, false, 121000);
    const r2 = IdleHibernate.onIdleChanged(state, true, 181000);
    const r2Obs = IdleHibernate.onCanHibernateResult(state, r2.intervalId, 0, '{"type":"s","data":["yes"]}');
    compare(r2Obs.action, "check_observer");
    const f2 = IdleHibernate.onObserverResult(state, r2Obs.intervalId, 0, '{"type":"a(ssssuu)","data":[[]]}', 1000);
    compare(f2.action, "report_failure");
    compare(f2.kind, "observer");

    // Next interval: rejected Hibernate request
    IdleHibernate.onIdleChanged(state, false, 182000);
    const r3 = IdleHibernate.onIdleChanged(state, true, 242000);
    const r3Obs = IdleHibernate.onCanHibernateResult(state, r3.intervalId, 0, '{"type":"s","data":["yes"]}');
    const obsReply = JSON.stringify({
      type: "a(ssssuu)",
      data: [[["sleep", "noir-lock", "Lock", "delay", 1000, 42]]]
    });
    const r3Req = IdleHibernate.onObserverResult(state, r3Obs.intervalId, 0, obsReply, 1000);
    compare(r3Req.action, "request_hibernate");
    const f3 = IdleHibernate.onHibernateResult(state, r3Req.intervalId, 1);
    compare(f3.action, "report_failure");
    compare(f3.kind, "request");
  }
}
