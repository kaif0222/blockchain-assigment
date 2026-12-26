// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {MockUSDC} from "../src/MockUSDC.sol";
import {MockVRFCoordinator} from "../src/MockVRFCoordinator.sol";
import {Lottery} from "../src/Lottery.sol";

/// @notice Local deployment: mock USDC + mock VRF coordinator + lottery
///         (10 USDC entry fee, 1-hour entry period).
///         On a real testnet you would pass the real USDC address and the
///         real Chainlink VRF coordinator address instead of the mocks.
contract DeployLottery is Script {
    function run() external returns (MockUSDC, MockVRFCoordinator, Lottery) {
        vm.startBroadcast();

        MockUSDC usdc = new MockUSDC();
        MockVRFCoordinator coordinator = new MockVRFCoordinator();
        Lottery lottery = new Lottery(
            address(usdc),
            address(coordinator),
            10e6, // 10 USDC entry fee (6 decimals)
            1 hours // entry period
        );

        vm.stopBroadcast();

        console.log("MockUSDC:          ", address(usdc));
        console.log("MockVRFCoordinator:", address(coordinator));
        console.log("Lottery:           ", address(lottery));
        return (usdc, coordinator, lottery);
    }
}
