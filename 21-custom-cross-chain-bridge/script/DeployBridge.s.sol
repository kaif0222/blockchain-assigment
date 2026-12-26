// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {Bridge} from "../src/Bridge.sol";

/// @notice Local demo: two bridges simulate two chains. Burns 30 tokens
///         on "chain A", then the deployer (acting as relayer) mints the
///         matching amount on "chain B".
contract DeployBridge is Script {
    function run() external {
        vm.startBroadcast();

        Bridge bridgeA = new Bridge(msg.sender); // deployer is the relayer
        Bridge bridgeB = new Bridge(msg.sender);

        bridgeA.mintInitial(msg.sender, 100 ether);
        bridgeA.token().approve(address(bridgeA), 30 ether);
        uint256 transferId = bridgeA.lock(30 ether, msg.sender, 2);
        console.log("Burned on chain A, transferId:", transferId);
        console.log("Chain A balance:", bridgeA.token().balanceOf(msg.sender));

        bridgeB.release(transferId, msg.sender, 30 ether);
        console.log("Minted on chain B, balance:", bridgeB.token().balanceOf(msg.sender));

        vm.stopBroadcast();
    }
}
