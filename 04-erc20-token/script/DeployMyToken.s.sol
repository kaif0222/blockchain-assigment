// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {MyToken} from "../src/MyToken.sol";

contract DeployMyToken is Script {
    function run() external returns (MyToken) {
        vm.startBroadcast();
        // Create 1,000,000 whole tokens; they all go to the deployer.
        MyToken token = new MyToken("My Token", "MTK", 1_000_000);
        vm.stopBroadcast();
        return token;
    }
}
