// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {ContractA} from "../src/ContractA.sol";
import {ContractB} from "../src/ContractB.sol";

contract DeployLowLevelCall is Script {
    function run() external returns (ContractA, ContractB) {
        vm.startBroadcast();
        ContractA contractA = new ContractA();
        ContractB contractB = new ContractB();
        vm.stopBroadcast();
        return (contractA, contractB);
    }
}
