// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {Caller} from "../src/Caller.sol";
import {Logic} from "../src/Logic.sol";

contract DeployDelegateCall is Script {
    function run() external returns (Caller, Logic) {
        vm.startBroadcast();
        Caller contractA = new Caller();
        Logic logicB = new Logic();
        vm.stopBroadcast();
        return (contractA, logicB);
    }
}
