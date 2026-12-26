// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {ValueStorage} from "../src/ValueStorage.sol";

contract DeployValueStorage is Script {
    function run() external returns (ValueStorage) {
        vm.startBroadcast();
        ValueStorage valueStorage = new ValueStorage();
        vm.stopBroadcast();
        return valueStorage;
    }
}
