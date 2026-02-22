// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {ArgumentSettlement} from "../src/ArgumentSettlement.sol";

contract Demo is Script {
    function run() external {
        // Anvil default accounts (public test keys — never use with real funds)
        address alice = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
        uint256 aliceKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
        address bob = 0x70997970C51812dc3A010C7d01b50e0d17dc79C8;
        uint256 bobKey = 0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d;

        // ─── Deploy ───
        vm.startBroadcast(aliceKey);
        ArgumentSettlement s = new ArgumentSettlement(alice, bob);
        vm.stopBroadcast();

        console.log("========================================");
        console.log("  ARGUMENT ON CHAIN - DEMO");
        console.log("========================================");
        console.log("Contract deployed to:", address(s));
        console.log("Alice (Party A):", alice);
        console.log("Bob   (Party B):", bob);
        console.log("");

        // ─── Argument #0: Alice proposes she won "who cooks better" ───
        console.log("--- Argument #0: who cooks better ---");
        vm.broadcast(aliceKey);
        s.proposeSettlement("who cooks better", "cooking", alice, bob);
        console.log("Alice proposed: she won 'who cooks better'");

        // Bob confirms
        vm.broadcast(bobKey);
        s.confirmSettlement(0);
        console.log("Bob confirmed. Settlement #0 is final!");

        ArgumentSettlement.Settlement memory s0 = s.getSettlement(0);
        console.log("  Winner:", s0.winner);
        console.log("  Hash:  ", vm.toString(s0.settlementHash));
        console.log("");

        // ─── Argument #1: Bob proposes he won "who gives better directions" ───
        console.log("--- Argument #1: who gives better directions ---");
        vm.broadcast(bobKey);
        s.proposeSettlement("who gives better directions", "navigation", bob, alice);
        console.log("Bob proposed: he won 'who gives better directions'");

        // Alice confirms
        vm.broadcast(aliceKey);
        s.confirmSettlement(1);
        console.log("Alice confirmed. Settlement #1 is final!");

        ArgumentSettlement.Settlement memory s1 = s.getSettlement(1);
        console.log("  Winner:", s1.winner);
        console.log("  Hash:  ", vm.toString(s1.settlementHash));
        console.log("");

        // ─── Argument #2: Alice proposes she won "who forgot to buy milk" ───
        console.log("--- Argument #2: who forgot to buy milk ---");
        vm.broadcast(aliceKey);
        s.proposeSettlement("who forgot to buy milk", "chores", alice, bob);
        console.log("Alice proposed: she won 'who forgot to buy milk'");

        // Bob rejects!
        vm.broadcast(bobKey);
        s.rejectSettlement(2);
        console.log("Bob REJECTED! Still disputed.");
        console.log("");

        // ─── Argument #3: Pending — not yet confirmed ───
        console.log("--- Argument #3: best movie pick (PENDING) ---");
        vm.broadcast(bobKey);
        s.proposeSettlement("best movie pick this week", "movies", bob, alice);
        console.log("Bob proposed: he had the best movie pick. Awaiting Alice...");
        console.log("");

        // ─── Scoreboard ───
        (address pA, uint256 aW, uint256 aL, address pB, uint256 bW, uint256 bL) = s.getScoreboard();
        console.log("========================================");
        console.log("  SCOREBOARD");
        console.log("========================================");
        console.log("Alice: %d wins, %d losses", aW, aL);
        console.log("Bob:   %d wins, %d losses", bW, bL);
        console.log("");

        // ─── Pending ───
        ArgumentSettlement.Settlement[] memory pending = s.getPendingSettlements();
        console.log("Pending settlements:", pending.length);
        for (uint256 i = 0; i < pending.length; i++) {
            console.log("  #%d - %s", pending[i].id, pending[i].topic);
        }
        console.log("");
        console.log("========================================");
        console.log("  DEMO COMPLETE");
        console.log("========================================");
        console.log("");
        console.log("Try interacting with cast:");
        console.log("  export CONTRACT=", address(s));
        console.log("  cast call $CONTRACT 'getScoreboard()(address,uint256,uint256,address,uint256,uint256)' --rpc-url http://127.0.0.1:8545");
    }
}
