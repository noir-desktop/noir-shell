import QtQuick
import QtTest
import "../shell/lib/idleLock.js" as IdleLock

TestCase {
  id: testCase
  name: "IdleLockLogic"

  function test_happy_path_single_request_per_interval() {
    const state = IdleLock.createState();
    IdleLock.reconfigure(state, { enabled: true, delayMinutes: 15, nowMs: 0 });

    const r1 = IdleLock.onIdleChanged(state, true, 15 * 60000);
    compare(r1.action, "request_lock");

    // Duplicate idle notification in the same interval does nothing.
    const rDup = IdleLock.onIdleChanged(state, true, 16 * 60000);
    compare(rDup.action, "none");

    // Activity resets the interval so the next idle period can lock again.
    const rAct = IdleLock.onIdleChanged(state, false, 17 * 60000);
    compare(rAct.action, "cancel_deadline");

    const r2 = IdleLock.onIdleChanged(state, true, 32 * 60000);
    compare(r2.action, "request_lock");
    verify(r2.intervalId !== r1.intervalId);
  }

  function test_credited_idle_time_waits_for_full_interval() {
    const state = IdleLock.createState();
    IdleLock.reconfigure(state, { enabled: true, delayMinutes: 15, nowMs: 10000 });

    // Compositor reports idle early because prior idle time was credited.
    const r1 = IdleLock.onIdleChanged(state, true, 10000 + 5 * 60000);
    compare(r1.action, "schedule_deadline");
    compare(r1.delayMs, 10 * 60000);

    // Wrong interval id or early expiration must not lock.
    compare(IdleLock.onDeadlineExpired(state, r1.intervalId + 1, 10000 + 15 * 60000).action, "none");

    const rEarly = IdleLock.onDeadlineExpired(state, r1.intervalId, 10000 + 14 * 60000);
    compare(rEarly.action, "schedule_deadline");
    compare(rEarly.delayMs, 60000);

    const rReady = IdleLock.onDeadlineExpired(state, r1.intervalId, 10000 + 15 * 60000);
    compare(rReady.action, "request_lock");
  }

  function test_disabled_or_activity_cancels_deadline() {
    const state = IdleLock.createState();
    IdleLock.reconfigure(state, { enabled: true, delayMinutes: 15, nowMs: 0 });

    const r1 = IdleLock.onIdleChanged(state, true, 5 * 60000);
    compare(r1.action, "schedule_deadline");

    const rAct = IdleLock.onIdleChanged(state, false, 6 * 60000);
    compare(rAct.action, "cancel_deadline");
    compare(IdleLock.onDeadlineExpired(state, r1.intervalId, 15 * 60000).action, "none");

    IdleLock.reconfigure(state, { enabled: false, delayMinutes: 15, nowMs: 20 * 60000 });
    compare(IdleLock.onIdleChanged(state, true, 40 * 60000).action, "none");
  }
}
