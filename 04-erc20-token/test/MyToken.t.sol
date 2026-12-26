// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MyToken} from "../src/MyToken.sol";

contract MyTokenTest is Test {
    MyToken public token;
    address public deployer = makeAddr("deployer");
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function setUp() public {
        // Deploy with 1000 whole tokens; deployer receives all of them.
        vm.prank(deployer);
        token = new MyToken("My Token", "MTK", 1000);
    }

    /// Token metadata and initial supply go to the deployer.
    function testMetadataAndInitialSupply() public view {
        assertEq(token.name(), "My Token");
        assertEq(token.symbol(), "MTK");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), 1000 ether);
        assertEq(token.balanceOf(deployer), 1000 ether);
    }

    /// Spec flow step 1: transfer tokens between two wallets.
    function testTransferBetweenWallets() public {
        // Deployer sends 100 MTK to Alice.
        vm.prank(deployer);
        token.transfer(alice, 100 ether);

        // Alice sends 30 MTK to Bob.
        vm.prank(alice);
        token.transfer(bob, 30 ether);

        assertEq(token.balanceOf(deployer), 900 ether);
        assertEq(token.balanceOf(alice), 70 ether);
        assertEq(token.balanceOf(bob), 30 ether);
    }

    /// transfer emits the Transfer event.
    function testTransferEmitsEvent() public {
        vm.expectEmit(true, true, true, true);
        emit Transfer(deployer, alice, 100 ether);

        vm.prank(deployer);
        token.transfer(alice, 100 ether);
    }

    /// Transferring more than your balance reverts.
    function testTransferInsufficientBalanceReverts() public {
        vm.prank(alice); // Alice has 0 tokens.
        vm.expectRevert("ERC20: insufficient balance");
        token.transfer(bob, 1 ether);
    }

    /// Spec flow step 2: approve a spender, then the spender uses
    /// transferFrom to move a limited amount. The allowance decreases.
    function testApproveAndTransferFromLimitedSpend() public {
        // Deployer gives Alice 100 MTK.
        vm.prank(deployer);
        token.transfer(alice, 100 ether);

        // Alice approves Bob to spend up to 40 of her tokens.
        vm.expectEmit(true, true, true, true);
        emit Approval(alice, bob, 40 ether);
        vm.prank(alice);
        token.approve(bob, 40 ether);
        assertEq(token.allowance(alice, bob), 40 ether);

        // Bob spends 25 of the 40, sending them to himself.
        vm.prank(bob);
        token.transferFrom(alice, bob, 25 ether);

        assertEq(token.balanceOf(alice), 75 ether);
        assertEq(token.balanceOf(bob), 25 ether);
        // Allowance went down by the amount spent: 40 - 25 = 15.
        assertEq(token.allowance(alice, bob), 15 ether);
    }

    /// Spending more than the approved allowance reverts.
    function testTransferFromExceedingAllowanceReverts() public {
        vm.prank(deployer);
        token.transfer(alice, 100 ether);

        vm.prank(alice);
        token.approve(bob, 40 ether);

        // Bob tries to spend 41, one more than approved.
        vm.prank(bob);
        vm.expectRevert("ERC20: insufficient allowance");
        token.transferFrom(alice, bob, 41 ether);
    }

    /// transferFrom without any approval reverts.
    function testTransferFromWithoutApprovalReverts() public {
        vm.prank(bob);
        vm.expectRevert("ERC20: insufficient allowance");
        token.transferFrom(deployer, bob, 1 ether);
    }
}
