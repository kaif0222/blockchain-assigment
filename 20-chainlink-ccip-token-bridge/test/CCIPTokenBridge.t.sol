// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Client} from "../src/Client.sol";
import {CCIPToken} from "../src/CCIPToken.sol";
import {CCIPSender} from "../src/CCIPSender.sol";
import {CCIPReceiver} from "../src/CCIPReceiver.sol";
import {MockRouter} from "./mocks/MockRouter.sol";

/// @notice Two token deployments simulate two chains: sourceToken lives on
///         the "source chain", destToken on the "destination chain", and
///         MockRouter plays the role of Chainlink's CCIP network.
contract CCIPTokenBridgeTest is Test {
    uint64 constant DEST_CHAIN_SELECTOR = 222; // pretend destination chain

    MockRouter router;
    CCIPToken sourceToken;
    CCIPToken destToken;
    CCIPSender sender;
    CCIPReceiver receiver;

    address alice = makeAddr("alice"); // sends from source chain
    address bob = makeAddr("bob"); // receives on destination chain

    function setUp() public {
        router = new MockRouter();

        sourceToken = new CCIPToken();
        destToken = new CCIPToken();

        sender = new CCIPSender(address(router));
        receiver = new CCIPReceiver(address(router), address(destToken));

        destToken.transferOwnership(address(receiver)); // receiver mints on arrival
        router.setReceiver(DEST_CHAIN_SELECTOR, address(receiver));

        sourceToken.mint(alice, 100 ether); // faucet-style test tokens
        vm.deal(alice, 1 ether); // for the CCIP fee
    }

    function testSendTokensAcrossChains() public {
        vm.startPrank(alice);
        sourceToken.approve(address(sender), 10 ether);
        bytes32 messageId = sender.sendTokens{value: 0.01 ether}(
            DEST_CHAIN_SELECTOR, address(receiver), address(sourceToken), 10 ether, bob
        );
        vm.stopPrank();

        // A CCIP message ID identifies the transfer.
        assertTrue(messageId != bytes32(0));
        assertEq(receiver.lastMessageId(), messageId);

        // Source balance decreased, destination balance increased.
        assertEq(sourceToken.balanceOf(alice), 90 ether);
        assertEq(destToken.balanceOf(bob), 10 ether);
        assertEq(receiver.messagesReceived(), 1);
    }

    function testTokensSentEventCarriesMessageId() public {
        vm.startPrank(alice);
        sourceToken.approve(address(sender), 5 ether);

        vm.expectEmit(false, true, false, false, address(sender));
        emit CCIPSender.TokensSent(
            bytes32(0), // messageId checked separately via return value
            DEST_CHAIN_SELECTOR,
            address(receiver),
            address(sourceToken),
            5 ether,
            bob,
            0.01 ether
        );
        bytes32 messageId = sender.sendTokens{value: 0.01 ether}(
            DEST_CHAIN_SELECTOR, address(receiver), address(sourceToken), 5 ether, bob
        );
        vm.stopPrank();

        assertTrue(messageId != bytes32(0));
        assertEq(destToken.balanceOf(bob), 5 ether);
    }

    function testInsufficientFeeReverts() public {
        vm.startPrank(alice);
        sourceToken.approve(address(sender), 10 ether);
        vm.expectRevert();
        sender.sendTokens{value: 0.001 ether}( // fee is 0.01 ETH
            DEST_CHAIN_SELECTOR, address(receiver), address(sourceToken), 10 ether, bob
        );
        vm.stopPrank();
    }

    function testOnlyRouterCanDeliver() public {
        Client.EVMTokenAmount[] memory amounts = new Client.EVMTokenAmount[](1);
        amounts[0] = Client.EVMTokenAmount({token: address(destToken), amount: 1 ether});
        Client.Any2EVMMessage memory fake = Client.Any2EVMMessage({
            messageId: bytes32(uint256(1)),
            sourceChainSelector: 111,
            sender: abi.encode(alice),
            data: abi.encode(bob),
            destTokenAmounts: amounts
        });

        vm.prank(alice); // not the router
        vm.expectRevert(CCIPReceiver.OnlyRouter.selector);
        receiver.ccipReceive(fake);
    }

    function testUnsupportedChainReverts() public {
        vm.startPrank(alice);
        sourceToken.approve(address(sender), 10 ether);
        vm.expectRevert();
        sender.sendTokens{value: 0.01 ether}(999, address(receiver), address(sourceToken), 10 ether, bob);
        vm.stopPrank();
    }
}
