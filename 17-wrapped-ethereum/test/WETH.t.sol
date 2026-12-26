// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {WETH} from "../src/WETH.sol";

contract WETHTest is Test {
    WETH weth;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        weth = new WETH();
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    function testDepositMintsOneToOne() public {
        vm.prank(alice);
        weth.deposit{value: 2 ether}();

        assertEq(weth.balanceOf(alice), 2 ether); // 2 ETH in -> 2 WETH
        assertEq(weth.totalSupply(), 2 ether);
        assertEq(address(weth).balance, 2 ether); // ETH held as backing
        assertEq(alice.balance, 8 ether);
    }

    function testSendingEthDirectlyAlsoWraps() public {
        vm.prank(alice);
        (bool success,) = address(weth).call{value: 1 ether}("");
        assertTrue(success);
        assertEq(weth.balanceOf(alice), 1 ether);
    }

    function testWithdrawPartOfBalance() public {
        vm.startPrank(alice);
        weth.deposit{value: 2 ether}();
        weth.withdraw(0.5 ether); // unwrap only part of the balance
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 1.5 ether);
        assertEq(weth.totalSupply(), 1.5 ether);
        assertEq(alice.balance, 8.5 ether); // got 0.5 ETH back
        assertEq(address(weth).balance, 1.5 ether);
    }

    function testBackingAlwaysEqualsSupply() public {
        vm.prank(alice);
        weth.deposit{value: 3 ether}();
        vm.prank(bob);
        weth.deposit{value: 1 ether}();
        vm.prank(alice);
        weth.withdraw(1.25 ether);

        // Every WETH is backed by exactly 1 ETH held in the contract.
        assertEq(address(weth).balance, weth.totalSupply());
    }

    function testWithdrawMoreThanBalanceReverts() public {
        vm.prank(alice);
        weth.deposit{value: 1 ether}();

        vm.prank(alice);
        vm.expectRevert(WETH.InsufficientBalance.selector);
        weth.withdraw(2 ether);
    }

    function testTransferAndTransferFrom() public {
        vm.prank(alice);
        weth.deposit{value: 2 ether}();

        vm.prank(alice);
        weth.transfer(bob, 0.5 ether);
        assertEq(weth.balanceOf(bob), 0.5 ether);

        vm.prank(alice);
        weth.approve(bob, 0.25 ether);
        vm.prank(bob);
        weth.transferFrom(alice, bob, 0.25 ether);
        assertEq(weth.balanceOf(bob), 0.75 ether);
        assertEq(weth.balanceOf(alice), 1.25 ether);
    }
}
