// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ArgumentSettlement} from "../src/ArgumentSettlement.sol";

contract ArgumentSettlementTest is Test {
    ArgumentSettlement public settlement;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");
    address public charlie = makeAddr("charlie");

    function setUp() public {
        settlement = new ArgumentSettlement(alice, bob);
    }

    // ============ Constructor ============

    function test_ConstructorSetsParties() public view {
        assertEq(settlement.partyA(), alice);
        assertEq(settlement.partyB(), bob);
    }

    // ============ Access Control ============

    function test_RevertWhen_NonPartyProposes() public {
        vm.prank(charlie);
        vm.expectRevert(ArgumentSettlement.NotAParty.selector);
        settlement.proposeSettlement("test", "general", alice, bob);
    }

    function test_RevertWhen_NonPartyConfirms() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(charlie);
        vm.expectRevert(ArgumentSettlement.NotAParty.selector);
        settlement.confirmSettlement(0);
    }

    function test_RevertWhen_NonPartyRejects() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(charlie);
        vm.expectRevert(ArgumentSettlement.NotAParty.selector);
        settlement.rejectSettlement(0);
    }

    // ============ Propose ============

    function test_ProposeSettlement() public {
        vm.prank(alice);
        uint256 id = settlement.proposeSettlement("who cooks better", "cooking", alice, bob);

        assertEq(id, 0);

        ArgumentSettlement.Settlement memory s = settlement.getSettlement(0);
        assertEq(s.id, 0);
        assertEq(s.topic, "who cooks better");
        assertEq(s.category, "cooking");
        assertEq(s.winner, alice);
        assertEq(s.loser, bob);
        assertEq(s.proposedBy, alice);
        assertEq(uint8(s.status), uint8(ArgumentSettlement.Status.Proposed));
        assertGt(s.proposedAt, 0);
        assertEq(s.settledAt, 0);
        assertEq(s.settlementHash, bytes32(0));
    }

    function test_ProposeByEitherParty() public {
        vm.prank(alice);
        uint256 id1 = settlement.proposeSettlement("topic1", "general", alice, bob);

        vm.prank(bob);
        uint256 id2 = settlement.proposeSettlement("topic2", "general", bob, alice);

        assertEq(id1, 0);
        assertEq(id2, 1);
    }

    function test_ProposeEmitsEvent() public {
        vm.prank(alice);
        vm.expectEmit(true, true, true, true);
        emit ArgumentSettlement.SettlementProposed(0, "dishes", "chores", alice, bob, alice);
        settlement.proposeSettlement("dishes", "chores", alice, bob);
    }

    function test_RevertWhen_InvalidWinnerLoser() public {
        vm.prank(alice);
        vm.expectRevert(ArgumentSettlement.InvalidWinnerLoser.selector);
        settlement.proposeSettlement("test", "general", charlie, bob);
    }

    function test_RevertWhen_WinnerAndLoserAreSame() public {
        vm.prank(alice);
        vm.expectRevert(ArgumentSettlement.InvalidWinnerLoser.selector);
        settlement.proposeSettlement("test", "general", alice, alice);
    }

    // ============ Confirm (Multi-sig) ============

    function test_ConfirmSettlement() public {
        vm.prank(alice);
        settlement.proposeSettlement("who cooks better", "cooking", alice, bob);

        vm.warp(block.timestamp + 1 hours);

        vm.prank(bob);
        settlement.confirmSettlement(0);

        ArgumentSettlement.Settlement memory s = settlement.getSettlement(0);
        assertEq(uint8(s.status), uint8(ArgumentSettlement.Status.Confirmed));
        assertGt(s.settledAt, 0);
        assertTrue(s.settlementHash != bytes32(0));

        assertEq(settlement.wins(alice), 1);
        assertEq(settlement.losses(bob), 1);
    }

    function test_ConfirmEmitsEvent() public {
        vm.prank(alice);
        settlement.proposeSettlement("dishes", "chores", alice, bob);

        vm.prank(bob);
        vm.expectEmit(true, true, false, false);
        emit ArgumentSettlement.SettlementConfirmed(0, "dishes", alice, bytes32(0));
        settlement.confirmSettlement(0);
    }

    function test_RevertWhen_ProposerConfirmsOwn() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(alice);
        vm.expectRevert(ArgumentSettlement.CannotConfirmOwnProposal.selector);
        settlement.confirmSettlement(0);
    }

    function test_RevertWhen_ConfirmNonexistent() public {
        vm.prank(alice);
        vm.expectRevert(ArgumentSettlement.SettlementNotFound.selector);
        settlement.confirmSettlement(999);
    }

    function test_RevertWhen_ConfirmAlreadyConfirmed() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(bob);
        settlement.confirmSettlement(0);

        vm.prank(bob);
        vm.expectRevert(ArgumentSettlement.NotInProposedState.selector);
        settlement.confirmSettlement(0);
    }

    // ============ Reject ============

    function test_RejectSettlement() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(bob);
        settlement.rejectSettlement(0);

        ArgumentSettlement.Settlement memory s = settlement.getSettlement(0);
        assertEq(uint8(s.status), uint8(ArgumentSettlement.Status.Rejected));
    }

    function test_RejectEmitsEvent() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(bob);
        vm.expectEmit(true, true, false, false);
        emit ArgumentSettlement.SettlementRejected(0, bob);
        settlement.rejectSettlement(0);
    }

    function test_RevertWhen_ProposerRejectsOwn() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(alice);
        vm.expectRevert(ArgumentSettlement.CannotConfirmOwnProposal.selector);
        settlement.rejectSettlement(0);
    }

    function test_RevertWhen_RejectAlreadyConfirmed() public {
        vm.prank(alice);
        settlement.proposeSettlement("test", "general", alice, bob);

        vm.prank(bob);
        settlement.confirmSettlement(0);

        vm.prank(bob);
        vm.expectRevert(ArgumentSettlement.NotInProposedState.selector);
        settlement.rejectSettlement(0);
    }

    // ============ Record (One-Step) ============

    function test_RecordSettlement() public {
        vm.prank(alice);
        uint256 id = settlement.recordSettlement("who cooks better", "cooking", alice, bob);

        assertEq(id, 0);

        ArgumentSettlement.Settlement memory s = settlement.getSettlement(0);
        assertEq(s.id, 0);
        assertEq(s.topic, "who cooks better");
        assertEq(s.category, "cooking");
        assertEq(s.winner, alice);
        assertEq(s.loser, bob);
        assertEq(s.proposedBy, alice);
        assertEq(uint8(s.status), uint8(ArgumentSettlement.Status.Confirmed));
        assertGt(s.proposedAt, 0);
        assertEq(s.settledAt, s.proposedAt);
        assertTrue(s.settlementHash != bytes32(0));
    }

    function test_RecordSettlement_UpdatesScoreboard() public {
        vm.prank(alice);
        settlement.recordSettlement("t1", "general", alice, bob);

        vm.prank(bob);
        settlement.recordSettlement("t2", "general", bob, alice);

        vm.prank(alice);
        settlement.recordSettlement("t3", "general", alice, bob);

        (address a, uint256 aW, uint256 aL, address b, uint256 bW, uint256 bL) =
            settlement.getScoreboard();

        assertEq(aW, 2);
        assertEq(aL, 1);
        assertEq(bW, 1);
        assertEq(bL, 2);
    }

    function test_RecordSettlement_AppearsInRecentHistory() public {
        vm.prank(alice);
        settlement.recordSettlement("topic1", "general", alice, bob);

        vm.warp(block.timestamp + 1);

        vm.prank(bob);
        settlement.recordSettlement("topic2", "general", bob, alice);

        ArgumentSettlement.Settlement[] memory recent = settlement.getRecentHistory(5);
        assertEq(recent.length, 2);
        assertEq(recent[0].id, 1);
        assertEq(recent[1].id, 0);
    }

    function test_RecordSettlement_DoesNotAppearInPending() public {
        vm.prank(alice);
        settlement.recordSettlement("recorded", "general", alice, bob);

        ArgumentSettlement.Settlement[] memory pending = settlement.getPendingSettlements();
        assertEq(pending.length, 0);
    }

    function test_RecordSettlement_EmitsEvent() public {
        vm.prank(alice);
        vm.expectEmit(true, true, true, false);
        emit ArgumentSettlement.SettlementRecorded(0, "dishes", "chores", alice, bob, bytes32(0));
        settlement.recordSettlement("dishes", "chores", alice, bob);
    }

    function test_RecordSettlement_HashUniqueness() public {
        vm.prank(alice);
        settlement.recordSettlement("topic1", "general", alice, bob);

        vm.warp(block.timestamp + 1);

        vm.prank(alice);
        settlement.recordSettlement("topic2", "general", alice, bob);

        ArgumentSettlement.Settlement memory s0 = settlement.getSettlement(0);
        ArgumentSettlement.Settlement memory s1 = settlement.getSettlement(1);
        assertTrue(s0.settlementHash != s1.settlementHash);
    }

    function test_RecordSettlement_IncrementsId() public {
        vm.prank(alice);
        uint256 id1 = settlement.recordSettlement("t1", "g", alice, bob);

        vm.prank(bob);
        uint256 id2 = settlement.recordSettlement("t2", "g", bob, alice);

        assertEq(id1, 0);
        assertEq(id2, 1);
        assertEq(settlement.getSettlementCount(), 2);
    }

    function test_RevertWhen_NonPartyRecords() public {
        vm.prank(charlie);
        vm.expectRevert(ArgumentSettlement.NotAParty.selector);
        settlement.recordSettlement("test", "general", alice, bob);
    }

    function test_RevertWhen_RecordInvalidWinnerLoser() public {
        vm.prank(alice);
        vm.expectRevert(ArgumentSettlement.InvalidWinnerLoser.selector);
        settlement.recordSettlement("test", "general", charlie, bob);
    }

    function test_RecordAndProposeMixedIds() public {
        vm.prank(alice);
        uint256 recordId = settlement.recordSettlement("recorded", "g", alice, bob);
        assertEq(recordId, 0);

        vm.prank(alice);
        uint256 proposeId = settlement.proposeSettlement("proposed", "g", alice, bob);
        assertEq(proposeId, 1);

        assertEq(settlement.getSettlementCount(), 2);
    }

    // ============ Queries ============

    function test_GetSettlementCount() public {
        assertEq(settlement.getSettlementCount(), 0);

        vm.prank(alice);
        settlement.proposeSettlement("t1", "g", alice, bob);
        assertEq(settlement.getSettlementCount(), 1);

        vm.prank(bob);
        settlement.proposeSettlement("t2", "g", bob, alice);
        assertEq(settlement.getSettlementCount(), 2);
    }

    function test_GetScoreboard() public {
        // Alice wins 2, Bob wins 1
        vm.prank(alice);
        settlement.proposeSettlement("t1", "g", alice, bob);
        vm.prank(bob);
        settlement.confirmSettlement(0);

        vm.prank(bob);
        settlement.proposeSettlement("t2", "g", alice, bob);
        vm.prank(alice);
        settlement.confirmSettlement(1);

        vm.prank(alice);
        settlement.proposeSettlement("t3", "g", bob, alice);
        vm.prank(bob);
        settlement.confirmSettlement(2);

        (address a, uint256 aW, uint256 aL, address b, uint256 bW, uint256 bL) =
            settlement.getScoreboard();

        assertEq(a, alice);
        assertEq(aW, 2);
        assertEq(aL, 1);
        assertEq(b, bob);
        assertEq(bW, 1);
        assertEq(bL, 2);
    }

    function test_GetRecentHistory() public {
        // Create 3 confirmed settlements
        for (uint256 i = 0; i < 3; i++) {
            vm.prank(alice);
            settlement.proposeSettlement(
                string(abi.encodePacked("topic", vm.toString(i))), "g", alice, bob
            );
            vm.prank(bob);
            settlement.confirmSettlement(i);
        }

        ArgumentSettlement.Settlement[] memory recent = settlement.getRecentHistory(2);
        assertEq(recent.length, 2);
        // Most recent first
        assertEq(recent[0].id, 2);
        assertEq(recent[1].id, 1);
    }

    function test_GetRecentHistory_SkipsNonConfirmed() public {
        vm.prank(alice);
        settlement.proposeSettlement("confirmed", "g", alice, bob);
        vm.prank(bob);
        settlement.confirmSettlement(0);

        vm.prank(alice);
        settlement.proposeSettlement("pending", "g", alice, bob);
        // Not confirmed

        vm.prank(alice);
        settlement.proposeSettlement("rejected", "g", alice, bob);
        vm.prank(bob);
        settlement.rejectSettlement(2);

        ArgumentSettlement.Settlement[] memory recent = settlement.getRecentHistory(10);
        assertEq(recent.length, 1);
        assertEq(recent[0].id, 0);
    }

    function test_GetPendingSettlements() public {
        vm.prank(alice);
        settlement.proposeSettlement("pending1", "g", alice, bob);

        vm.prank(alice);
        settlement.proposeSettlement("confirmed", "g", alice, bob);
        vm.prank(bob);
        settlement.confirmSettlement(1);

        vm.prank(bob);
        settlement.proposeSettlement("pending2", "g", bob, alice);

        ArgumentSettlement.Settlement[] memory pending = settlement.getPendingSettlements();
        assertEq(pending.length, 2);
        assertEq(pending[0].id, 0);
        assertEq(pending[1].id, 2);
    }

    // ============ Edge Cases ============

    function test_MultipleSettlementsSameTopic() public {
        vm.prank(alice);
        settlement.proposeSettlement("dishes", "chores", alice, bob);
        vm.prank(bob);
        settlement.confirmSettlement(0);

        vm.prank(bob);
        settlement.proposeSettlement("dishes", "chores", bob, alice);
        vm.prank(alice);
        settlement.confirmSettlement(1);

        assertEq(settlement.wins(alice), 1);
        assertEq(settlement.wins(bob), 1);
    }

    function test_SettlementHashUniqueness() public {
        vm.prank(alice);
        settlement.proposeSettlement("topic1", "g", alice, bob);
        vm.prank(bob);
        settlement.confirmSettlement(0);

        vm.warp(block.timestamp + 1);

        vm.prank(alice);
        settlement.proposeSettlement("topic2", "g", alice, bob);
        vm.prank(bob);
        settlement.confirmSettlement(1);

        ArgumentSettlement.Settlement memory s0 = settlement.getSettlement(0);
        ArgumentSettlement.Settlement memory s1 = settlement.getSettlement(1);
        assertTrue(s0.settlementHash != s1.settlementHash);
    }
}
