// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MockVRFCoordinator} from "../src/MockVRFCoordinator.sol";
import {Lottery} from "../src/Lottery.sol";

contract LotteryTest is Test {
    MockUSDC usdc;
    MockVRFCoordinator coordinator;
    Lottery lottery;

    uint256 constant FEE = 10e6; // 10 USDC (6 decimals)
    uint256 constant INTERVAL = 1 hours;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address carol = makeAddr("carol");

    function setUp() public {
        usdc = new MockUSDC();
        coordinator = new MockVRFCoordinator();
        lottery = new Lottery(address(usdc), address(coordinator), FEE, INTERVAL);

        // Give each player 100 test USDC.
        address[3] memory players = [alice, bob, carol];
        for (uint256 i = 0; i < players.length; i++) {
            vm.prank(players[i]);
            usdc.mint(100e6);
        }
    }

    function _enter(address player) internal {
        vm.startPrank(player);
        usdc.approve(address(lottery), FEE);
        lottery.enterLottery();
        vm.stopPrank();
    }

    /// Spec: players enter by paying the USDC entry fee into the pot.
    function testEnterWithUSDC() public {
        _enter(alice);
        _enter(bob);

        assertEq(lottery.getPlayersCount(), 2);
        assertEq(lottery.getPot(), FEE * 2);
        assertEq(usdc.balanceOf(alice), 100e6 - FEE);
    }

    /// Spec: checkUpkeep is false before the entry period ends.
    function testUpkeepFalseBeforeTime() public {
        _enter(alice);
        (bool needed,) = lottery.checkUpkeep("");
        assertFalse(needed);

        // And performUpkeep refuses to start early.
        vm.expectRevert("Upkeep not needed yet");
        lottery.performUpkeep("");
    }

    /// Spec: after the period, performUpkeep requests randomness, the
    /// mock coordinator fulfills it, the winner gets the whole pot,
    /// and the next round opens and is enterable.
    function testFullDrawAndNextRound() public {
        _enter(alice);
        _enter(bob);
        _enter(carol);
        uint256 pot = FEE * 3;

        // Entry period ends.
        vm.warp(block.timestamp + INTERVAL + 1);
        (bool needed,) = lottery.checkUpkeep("");
        assertTrue(needed);

        // Automation starts the draw -> VRF request #1.
        lottery.performUpkeep("");
        assertEq(uint256(lottery.state()), uint256(Lottery.State.Calculating));

        // Nobody can enter while the draw is in progress.
        vm.prank(alice);
        vm.expectRevert("Lottery is not open");
        lottery.enterLottery();

        // VRF fulfills with word 4 -> winner index 4 % 3 = 1 -> bob.
        uint256 bobBefore = usdc.balanceOf(bob);
        coordinator.fulfillRandomWords(1, 4);

        assertEq(lottery.recentWinner(), bob);
        assertEq(usdc.balanceOf(bob), bobBefore + pot); // whole pot
        assertEq(lottery.getPot(), 0);

        // Next round: open, players cleared, round incremented, enterable.
        assertEq(uint256(lottery.state()), uint256(Lottery.State.Open));
        assertEq(lottery.getPlayersCount(), 0);
        assertEq(lottery.round(), 2);

        _enter(carol);
        assertEq(lottery.getPlayersCount(), 1);
        assertEq(lottery.getPot(), FEE);
    }
}
