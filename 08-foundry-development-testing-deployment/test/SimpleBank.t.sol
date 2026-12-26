// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {SimpleBank} from "../src/SimpleBank.sol";

contract SimpleBankTest is Test {
    SimpleBank bank;
    address user = makeAddr("user");

    function setUp() public {
        bank = new SimpleBank();
        vm.deal(user, 10 ether); // give the test user some ETH
    }

    /// A successful call: depositing 1 ether records a 1 ether balance.
    function testDepositWorks() public {
        vm.prank(user);
        bank.deposit{value: 1 ether}();

        assertEq(bank.getBalance(user), 1 ether);
        assertEq(address(bank).balance, 1 ether);
    }

    /// Another successful call: withdraw gives the ETH back.
    function testWithdrawWorks() public {
        vm.startPrank(user);
        bank.deposit{value: 2 ether}();
        bank.withdraw(0.5 ether);
        vm.stopPrank();

        assertEq(bank.getBalance(user), 1.5 ether);
    }

    /// A call that SHOULD revert: withdrawing more than you deposited.
    /// vm.expectRevert() says "the next call must fail with this message".
    function testWithdrawTooMuchReverts() public {
        vm.prank(user);
        bank.deposit{value: 1 ether}();

        vm.prank(user);
        vm.expectRevert("Not enough balance");
        bank.withdraw(2 ether); // only 1 ether in the bank -> reverts
    }

    /// A call that SHOULD revert: depositing 0 ETH.
    function testDepositZeroReverts() public {
        vm.prank(user);
        vm.expectRevert("Deposit must be more than 0");
        bank.deposit{value: 0}();
    }
}
