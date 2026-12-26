// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ERC1967Proxy} from "../src/ERC1967Proxy.sol";
import {StableCoin} from "../src/StableCoin.sol";
import {StableCoinEngineV1} from "../src/StableCoinEngineV1.sol";
import {StableCoinEngineV2} from "../src/StableCoinEngineV2.sol";
import {MockV3Aggregator} from "../test/mocks/MockV3Aggregator.sol";

/// @notice Deploys the fee-free V1 engine behind a UUPS proxy, opens a
///         position, upgrades to V2 ($1 mint fee), and mints again so the
///         treasury fee can be seen in the logs.
contract DeployStableCoinFeeUUPS is Script {
    function run() external {
        address treasury = address(0x7EA5); // demo treasury address
        vm.startBroadcast();

        MockV3Aggregator priceFeed = new MockV3Aggregator(8, 2000e8);
        StableCoin dsc = new StableCoin();

        StableCoinEngineV1 implementationV1 = new StableCoinEngineV1();
        bytes memory initData =
            abi.encodeCall(StableCoinEngineV1.initialize, (address(dsc), address(priceFeed), treasury, msg.sender));
        ERC1967Proxy proxy = new ERC1967Proxy(address(implementationV1), initData);
        dsc.transferOwnership(address(proxy)); // proxy owns mint/burn rights

        StableCoinEngineV1 engine = StableCoinEngineV1(address(proxy));
        engine.depositCollateral{value: 1 ether}();
        engine.mintStableCoin(500 ether);
        console.log("Engine proxy:", address(proxy));
        console.log("V1 version:", engine.version());
        console.log("Treasury DSC after V1 mint (fee-free):", dsc.balanceOf(treasury));

        StableCoinEngineV2 implementationV2 = new StableCoinEngineV2();
        engine.upgradeToAndCall(address(implementationV2), "");

        StableCoinEngineV2 engineV2 = StableCoinEngineV2(address(proxy));
        engineV2.mintStableCoin(100 ether);
        console.log("V2 version:", engineV2.version());
        console.log("Treasury DSC after V2 mint ($1 fee):", dsc.balanceOf(treasury));
        console.log("Debt after upgrade + mint:", engineV2.stableCoinMinted(msg.sender));

        vm.stopBroadcast();
    }
}
