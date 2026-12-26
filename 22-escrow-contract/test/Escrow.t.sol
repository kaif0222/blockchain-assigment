// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Escrow} from "../src/Escrow.sol";

contract EscrowTest is Test {
    Escrow public escrow;
    address public buyer = makeAddr("buyer");
    address public seller = makeAddr("seller");
    address public arbiter = makeAddr("arbiter");

    function setUp() public {
        vm.deal(buyer, 10 ether);
        vm.prank(buyer);
        escrow = new Escrow(seller, arbiter);
    }

    function testDeposit() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();
        assertEq(address(escrow).balance, 1 ether);
        assertEq(escrow.amount(), 1 ether);
        assertEq(uint256(escrow.state()), uint256(Escrow.State.AWAITING_DELIVERY));
    }

    function testOnlyBuyerCanDeposit() public {
        vm.deal(seller, 1 ether);
        vm.prank(seller);
        vm.expectRevert("Only buyer");
        escrow.deposit{value: 1 ether}();
    }

    function testConfirmDeliveryReleasesToSeller() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();

        vm.prank(buyer);
        escrow.confirmDelivery();

        assertEq(seller.balance, 1 ether);
        assertEq(address(escrow).balance, 0);
        assertEq(uint256(escrow.state()), uint256(Escrow.State.COMPLETE));
    }

    function testArbiterCanRefundBuyer() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();

        vm.prank(arbiter);
        escrow.refundBuyer();

        assertEq(buyer.balance, 10 ether);
        assertEq(uint256(escrow.state()), uint256(Escrow.State.REFUNDED));
    }

    function testArbiterCanReleaseToSeller() public {
        vm.prank(buyer);
        escrow.deposit{value: 1 ether}();

        vm.prank(arbiter);
        escrow.releaseToSeller();

        assertEq(seller.balance, 1 ether);
        assertEq(uint256(escrow.state()), uint256(Escrow.State.COMPLETE));
    }

    function testCannotConfirmBeforeDeposit() public {
        vm.prank(buyer);
        vm.expectRevert("Not awaiting delivery");
        escrow.confirmDelivery();
    }
}
