// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "../src/MultiSigWallet.sol";

contract MultiSigWalletTest is Test {
    MultiSigWallet wallet;

    address owner1 = makeAddr("owner1");
    address owner2 = makeAddr("owner2");
    address owner3 = makeAddr("owner3");
    address receiver = makeAddr("receiver");
    address stranger = makeAddr("stranger");

    function setUp() public {
        wallet = new MultiSigWallet([owner1, owner2, owner3]);
        vm.deal(address(wallet), 10 ether); // fund the wallet
    }

    /// Spec: exactly 3 owners.
    function testHasThreeOwners() public view {
        assertEq(wallet.owners(0), owner1);
        assertEq(wallet.owners(1), owner2);
        assertEq(wallet.owners(2), owner3);
        assertTrue(wallet.isOwner(owner1));
        assertTrue(wallet.isOwner(owner2));
        assertTrue(wallet.isOwner(owner3));
        assertFalse(wallet.isOwner(stranger));
        assertEq(wallet.REQUIRED_APPROVALS(), 2);
    }

    /// Spec: 2 distinct approvals -> payment executes.
    function testTwoApprovalsExecutePayment() public {
        vm.prank(owner1);
        uint256 txId = wallet.submitTransaction(receiver, 1 ether);

        vm.prank(owner1);
        wallet.approveTransaction(txId);
        vm.prank(owner2);
        wallet.approveTransaction(txId);

        uint256 receiverBefore = receiver.balance;
        vm.prank(owner3);
        wallet.executeTransaction(txId);

        assertEq(receiver.balance, receiverBefore + 1 ether);
        assertEq(address(wallet).balance, 9 ether);
    }

    /// Spec: 1 approval is insufficient -> execute reverts.
    function testOneApprovalIsInsufficient() public {
        vm.prank(owner1);
        uint256 txId = wallet.submitTransaction(receiver, 1 ether);

        vm.prank(owner1);
        wallet.approveTransaction(txId);

        vm.prank(owner1);
        vm.expectRevert("Need 2 approvals");
        wallet.executeTransaction(txId);
    }

    /// Spec: the same owner approving twice does not count (reverts),
    /// so one owner alone can never reach 2 approvals.
    function testSameOwnerCannotApproveTwice() public {
        vm.prank(owner1);
        uint256 txId = wallet.submitTransaction(receiver, 1 ether);

        vm.prank(owner1);
        wallet.approveTransaction(txId);

        vm.prank(owner1);
        vm.expectRevert("Already approved by you");
        wallet.approveTransaction(txId);
    }

    /// Spec: a completed payment executes only once.
    function testExecutesOnlyOnce() public {
        vm.prank(owner1);
        uint256 txId = wallet.submitTransaction(receiver, 1 ether);

        vm.prank(owner1);
        wallet.approveTransaction(txId);
        vm.prank(owner2);
        wallet.approveTransaction(txId);

        vm.prank(owner1);
        wallet.executeTransaction(txId);
        uint256 receiverAfterFirst = receiver.balance;

        vm.prank(owner2);
        vm.expectRevert("Already executed");
        wallet.executeTransaction(txId);

        assertEq(receiver.balance, receiverAfterFirst); // not paid twice
    }

    /// Only owners can submit / approve; the wallet receives ETH.
    function testOnlyOwnersAndReceive() public {
        vm.prank(stranger);
        vm.expectRevert("Not an owner");
        wallet.submitTransaction(receiver, 1 ether);

        vm.deal(stranger, 1 ether);
        vm.prank(stranger);
        (bool ok,) = address(wallet).call{value: 1 ether}("");
        assertTrue(ok);
        assertEq(address(wallet).balance, 11 ether);
    }
}
