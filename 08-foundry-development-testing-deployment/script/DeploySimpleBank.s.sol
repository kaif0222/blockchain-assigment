// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {SimpleBank} from "../src/SimpleBank.sol";

/// @notice Deployment script. The same script works for local Anvil and
///         for a testnet — only the --rpc-url and --private-key flags change.
///         See README.md for the exact commands.
contract DeploySimpleBank is Script {
    function run() external returns (SimpleBank) {
        vm.startBroadcast();
        SimpleBank bank = new SimpleBank();
        vm.stopBroadcast();

        console.log("SimpleBank deployed at:", address(bank));
        return bank;
    }
}
