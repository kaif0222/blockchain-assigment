// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {TransferAuthorizationToken} from "../src/TransferAuthorizationToken.sol";

contract TransferAuthorizationTokenTest is Test {
    TransferAuthorizationToken token;

    uint256 holderPrivateKey = 0xCAFE;
    address holder; // token owner who signs
    address recipient = makeAddr("recipient");
    address relayer = makeAddr("relayer"); // second wallet, pays gas

    uint256 constant AMOUNT = 100 ether;

    function setUp() public {
        token = new TransferAuthorizationToken(10000 ether);
        holder = vm.addr(holderPrivateKey);
        // Give the holder some tokens to authorize transfers of.
        token.transfer(holder, 1000 ether);
    }

    /// @notice Helper: holder signs an authorization off-chain.
    function signAuthorization(address to, uint256 value, uint256 validAfter, uint256 validBefore, bytes32 nonce)
        internal
        view
        returns (bytes memory)
    {
        bytes32 digest = token.authorizationDigest(holder, to, value, validAfter, validBefore, nonce);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(holderPrivateKey, digest);
        return abi.encodePacked(r, s, v);
    }

    /// @notice The main spec flow: holder signs, RELAYER submits and
    ///         pays gas, tokens move holder -> recipient.
    function testRelayerSubmitsSignedTransfer() public {
        uint256 validAfter = block.timestamp;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256("nonce-1");
        bytes memory signature = signAuthorization(recipient, AMOUNT, validAfter, validBefore, nonce);

        vm.warp(block.timestamp + 1); // move inside the validity window

        uint256 holderBefore = token.balanceOf(holder);
        vm.prank(relayer); // second wallet submits it
        token.transferWithAuthorization(holder, recipient, AMOUNT, validAfter, validBefore, nonce, signature);

        assertEq(token.balanceOf(recipient), AMOUNT);
        assertEq(token.balanceOf(holder), holderBefore - AMOUNT);
        assertTrue(token.authorizationState(holder, nonce));
    }

    /// @notice Once only: submitting the same authorization again reverts.
    function testAuthorizationWorksOnlyOnce() public {
        uint256 validAfter = block.timestamp;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256("nonce-2");
        bytes memory signature = signAuthorization(recipient, AMOUNT, validAfter, validBefore, nonce);

        vm.warp(block.timestamp + 1);
        vm.prank(relayer);
        token.transferWithAuthorization(holder, recipient, AMOUNT, validAfter, validBefore, nonce, signature);

        // Replay attempt with the exact same signature:
        vm.prank(relayer);
        vm.expectRevert("Authorization already used");
        token.transferWithAuthorization(holder, recipient, AMOUNT, validAfter, validBefore, nonce, signature);
    }

    function testExpiredAuthorizationReverts() public {
        uint256 validAfter = block.timestamp;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256("nonce-3");
        bytes memory signature = signAuthorization(recipient, AMOUNT, validAfter, validBefore, nonce);

        vm.warp(validBefore + 1); // after expiry
        vm.prank(relayer);
        vm.expectRevert("Authorization expired");
        token.transferWithAuthorization(holder, recipient, AMOUNT, validAfter, validBefore, nonce, signature);
    }

    function testNotYetValidAuthorizationReverts() public {
        uint256 validAfter = block.timestamp + 1 hours; // starts in the future
        uint256 validBefore = block.timestamp + 2 hours;
        bytes32 nonce = keccak256("nonce-4");
        bytes memory signature = signAuthorization(recipient, AMOUNT, validAfter, validBefore, nonce);

        vm.prank(relayer);
        vm.expectRevert("Authorization not yet valid");
        token.transferWithAuthorization(holder, recipient, AMOUNT, validAfter, validBefore, nonce, signature);
    }

    function testTamperedAmountReverts() public {
        uint256 validAfter = block.timestamp;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 nonce = keccak256("nonce-5");
        bytes memory signature = signAuthorization(recipient, AMOUNT, validAfter, validBefore, nonce);

        vm.warp(block.timestamp + 1);
        // Relayer tries to take more than the holder signed for.
        vm.prank(relayer);
        vm.expectRevert("Invalid signature");
        token.transferWithAuthorization(holder, recipient, AMOUNT * 10, validAfter, validBefore, nonce, signature);
    }

    function testBasicErc20StillWorks() public {
        token.transfer(recipient, 5 ether);
        assertEq(token.balanceOf(recipient), 5 ether);

        token.approve(relayer, 3 ether);
        vm.prank(relayer);
        token.transferFrom(address(this), recipient, 3 ether);
        assertEq(token.balanceOf(recipient), 8 ether);
    }
}
