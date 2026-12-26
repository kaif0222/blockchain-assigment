// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {StableCoin} from "../src/StableCoin.sol";
import {StableCoinEngine} from "../src/StableCoinEngine.sol";
import {MockV3Aggregator} from "../test/mocks/MockV3Aggregator.sol";

/// @notice Local deploy: mock ETH/USD feed at $2,000, stablecoin + engine,
///         then hand token ownership to the engine so it can mint/burn.
///         On Sepolia you would pass the real Chainlink ETH/USD feed
///         address instead of deploying the mock.
contract DeployStableCoin is Script {
    function run() external {
        vm.startBroadcast();

        MockV3Aggregator priceFeed = new MockV3Aggregator(8, 2000e8);
        StableCoin dsc = new StableCoin();
        StableCoinEngine engine = new StableCoinEngine(address(dsc), address(priceFeed));
        dsc.transferOwnership(address(engine));

        console.log("Price feed (mock):", address(priceFeed));
        console.log("StableCoin:", address(dsc));
        console.log("Engine:", address(engine));

        vm.stopBroadcast();
    }
}
