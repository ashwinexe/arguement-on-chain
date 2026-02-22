// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {ArgumentSettlement} from "../src/ArgumentSettlement.sol";

contract DeployArgumentSettlement is Script {
    function run() external {
        address partyA = vm.envAddress("PARTY_A_ADDRESS");
        address partyB = vm.envAddress("PARTY_B_ADDRESS");

        vm.startBroadcast();

        ArgumentSettlement settlement = new ArgumentSettlement(partyA, partyB);

        vm.stopBroadcast();

        console.log("ArgumentSettlement deployed to:", address(settlement));
        console.log("Party A:", partyA);
        console.log("Party B:", partyB);
    }
}
