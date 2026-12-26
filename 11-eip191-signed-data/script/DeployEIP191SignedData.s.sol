// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {EIP191SignedData} from "../src/EIP191SignedData.sol";

contract DeployEIP191SignedData is Script {
    function run() external returns (EIP191SignedData) {
        vm.startBroadcast();
        EIP191SignedData verifier = new EIP191SignedData();
        vm.stopBroadcast();
        return verifier;
    }
}
