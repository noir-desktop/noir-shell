import QtQuick
import QtTest
import "../shell/lib/overview.js" as OverviewLogic

TestCase {
  name: "OverviewTabs"

  function test_tab_row_hidden_for_zero_or_one() {
    verify(!OverviewLogic.tabRowVisible([]));
    verify(!OverviewLogic.tabRowVisible([{ id: "overview" }]));
  }

  function test_tab_row_shown_for_two_or_more() {
    verify(OverviewLogic.tabRowVisible([{ id: "a" }, { id: "b" }]));
    verify(OverviewLogic.tabRowVisible([{ id: "a" }, { id: "b" }, { id: "c" }]));
  }

  function test_next_tab_forward() {
    compare(OverviewLogic.nextTab(0, 1, 4), 1);
  }

  function test_next_tab_wraps_forward() {
    compare(OverviewLogic.nextTab(3, 1, 4), 0);
  }

  function test_next_tab_wraps_backward() {
    compare(OverviewLogic.nextTab(0, -1, 4), 3);
  }

  function test_next_tab_empty() {
    compare(OverviewLogic.nextTab(0, 1, 0), 0);
  }
}
