// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {CCIPToken} from "../src/CCIPToken.sol";
import {CCIPSender} from "../src/CCIPSender.sol";
import {CCIPReceiver} from "../src/CCIPReceiver.sol";
import {MockRouter} from "../test/mocks/MockRouter.sol";

/// @notice Local demo of the full CCIP flow with the mock router:
///         deploy source + destination tokens, sender and receiver,
///         then bridge 10 tokens and log the messageId and balances.
contract DeployCCIPBridge is Script {
    uint64 constant DEST_CHAIN_SELECTOR = 222;

    function run() external {
        vm.startBroadcast();

        MockRouter router = new MockRouter();
        CCIPToken sourceToken = new CCIPToken();
        CCIPToken destToken = new CCIPToken();
        CCIPSender sender = new CCIPSender(address(router));
        CCIPReceiver receiver = new CCIPReceiver(address(router), address(destToken));
        destToken.transferOwnership(address(receiver));
        router.setReceiver(DEST_CHAIN_SELECTOR, address(receiver));

        sourceToken.mint(msg.sender, 100 ether);
        sourceToken.approve(address(sender), 10 ether);
        bytes32 messageId = sender.sendTokens{value: 0.01 ether}(
            DEST_CHAIN_SELECTOR, address(receiver), address(sourceToken), 10 ether, msg.sender
        );

        console.log("CCIP messageId:");
        console.logBytes32(messageId);
        console.log("Source balance after send:", sourceToken.balanceOf(msg.sender));
        console.log("Destination balance after receive:", destToken.balanceOf(msg.sender));

        vm.stopBroadcast();
    }
}
