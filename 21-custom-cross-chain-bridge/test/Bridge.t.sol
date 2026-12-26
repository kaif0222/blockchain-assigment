// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Bridge} from "../src/Bridge.sol";
import {BridgeToken} from "../src/BridgeToken.sol";

/// @notice Two Bridge deployments simulate two chains: bridgeA on chain A,
///         bridgeB on chain B. The test itself plays the backend relayer
///         between them, exactly like the real off-chain service would.
contract BridgeTest is Test {
    Bridge bridgeA;
    Bridge bridgeB;
    BridgeToken tokenA;
    BridgeToken tokenB;

    address relayer = makeAddr("relayer"); // authorized backend
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address stranger = makeAddr("stranger");

    uint256 constant CHAIN_A = 1;
    uint256 constant CHAIN_B = 2;

    function setUp() public {
        bridgeA = new Bridge(relayer);
        bridgeB = new Bridge(relayer);
        tokenA = bridgeA.token();
        tokenB = bridgeB.token();

        bridgeA.mintInitial(alice, 100 ether); // Alice starts on chain A
    }

    function testBurnOnAAndMintOnB() public {
        // 1. Alice burns 30 tokens on chain A.
        vm.startPrank(alice);
        tokenA.approve(address(bridgeA), 30 ether);
        uint256 transferId = bridgeA.lock(30 ether, bob, CHAIN_B);
        vm.stopPrank();

        assertEq(tokenA.balanceOf(alice), 70 ether);
        assertEq(tokenA.totalSupply(), 70 ether); // burned, supply dropped

        // 2. Relayer confirms the burn and mints the same amount on B.
        vm.prank(relayer);
        bridgeB.release(transferId, bob, 30 ether);

        assertEq(tokenB.balanceOf(bob), 30 ether);
        assertEq(tokenB.totalSupply(), 30 ether);
        assertTrue(bridgeB.processedTransfers(transferId));

        // Combined supply across both chains is unchanged: 70 + 30 = 100.
        assertEq(tokenA.totalSupply() + tokenB.totalSupply(), 100 ether);
    }

    function testSameTransferIdCannotBeProcessedTwice() public {
        vm.startPrank(alice);
        tokenA.approve(address(bridgeA), 10 ether);
        uint256 transferId = bridgeA.lock(10 ether, bob, CHAIN_B);
        vm.stopPrank();

        vm.prank(relayer);
        bridgeB.release(transferId, bob, 10 ether);

        // Replaying the same transferId must revert — no double mint.
        vm.prank(relayer);
        vm.expectRevert(abi.encodeWithSelector(Bridge.TransferAlreadyProcessed.selector, transferId));
        bridgeB.release(transferId, bob, 10 ether);

        assertEq(tokenB.balanceOf(bob), 10 ether);
    }

    function testNonRelayerCannotRelease() public {
        vm.prank(stranger);
        vm.expectRevert(Bridge.NotRelayer.selector);
        bridgeB.release(1, bob, 10 ether);
    }

    function testBridgeBackFromBToA() public {
        // A -> B first.
        vm.startPrank(alice);
        tokenA.approve(address(bridgeA), 40 ether);
        uint256 idAB = bridgeA.lock(40 ether, bob, CHAIN_B);
        vm.stopPrank();
        vm.prank(relayer);
        bridgeB.release(idAB, bob, 40 ether);

        // Then B -> A: Bob burns on B, relayer mints back on A.
        vm.startPrank(bob);
        tokenB.approve(address(bridgeB), 15 ether);
        uint256 idBA = bridgeB.lock(15 ether, alice, CHAIN_A);
        vm.stopPrank();
        vm.prank(relayer);
        bridgeA.release(idBA, alice, 15 ether);

        assertEq(tokenA.balanceOf(alice), 75 ether); // 100 - 40 + 15
        assertEq(tokenB.balanceOf(bob), 25 ether); // 40 - 15
        assertEq(tokenA.totalSupply() + tokenB.totalSupply(), 100 ether);
    }

    function testLockWithoutApprovalReverts() public {
        vm.prank(alice);
        vm.expectRevert(); // bridge has no allowance to burn
        bridgeA.lock(10 ether, bob, CHAIN_B);
    }

    function testLockMoreThanBalanceReverts() public {
        vm.startPrank(alice);
        tokenA.approve(address(bridgeA), 1000 ether);
        vm.expectRevert();
        bridgeA.lock(1000 ether, bob, CHAIN_B);
        vm.stopPrank();
    }

    function testEachLockGetsUniqueTransferId() public {
        vm.startPrank(alice);
        tokenA.approve(address(bridgeA), 30 ether);
        uint256 first = bridgeA.lock(10 ether, bob, CHAIN_B);
        uint256 second = bridgeA.lock(20 ether, bob, CHAIN_B);
        vm.stopPrank();

        assertEq(first, 1);
        assertEq(second, 2);
    }
}
