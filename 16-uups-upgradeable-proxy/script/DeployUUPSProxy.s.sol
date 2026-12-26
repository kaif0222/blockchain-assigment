// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ERC1967Proxy} from "../src/ERC1967Proxy.sol";
import {CounterV1} from "../src/CounterV1.sol";
import {CounterV2} from "../src/CounterV2.sol";

/// @notice Deploys CounterV1 behind a UUPS proxy, sets a value through the
///         proxy, upgrades to CounterV2 (adds increment()), and shows the
///         value is preserved at the same proxy address.
contract DeployUUPSProxy is Script {
    function run() external {
        vm.startBroadcast();

        CounterV1 implementationV1 = new CounterV1();
        bytes memory initData = abi.encodeCall(CounterV1.initialize, (msg.sender));
        ERC1967Proxy proxy = new ERC1967Proxy(address(implementationV1), initData);

        CounterV1 counter = CounterV1(address(proxy));
        counter.setNumber(42);
        console.log("Proxy address:", address(proxy));
        console.log("Version before upgrade:", counter.version());
        console.log("Number before upgrade:", counter.number());

        CounterV2 implementationV2 = new CounterV2();
        counter.upgradeToAndCall(address(implementationV2), "");

        CounterV2 counterV2 = CounterV2(address(proxy));
        console.log("Version after upgrade:", counterV2.version());
        console.log("Number after upgrade (preserved):", counterV2.number());
        counterV2.increment();
        console.log("Number after increment():", counterV2.number());

        vm.stopBroadcast();
    }
}
