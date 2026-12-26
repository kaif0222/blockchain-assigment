// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC1967Proxy} from "../src/ERC1967Proxy.sol";
import {CounterV1} from "../src/CounterV1.sol";
import {CounterV2} from "../src/CounterV2.sol";

contract UUPSProxyTest is Test {
    address owner = makeAddr("owner");
    address stranger = makeAddr("stranger");

    ERC1967Proxy proxy;
    CounterV1 counter; // typed view of the proxy address

    function setUp() public {
        CounterV1 implementation = new CounterV1();
        bytes memory initData = abi.encodeCall(CounterV1.initialize, (owner));
        proxy = new ERC1967Proxy(address(implementation), initData);
        counter = CounterV1(address(proxy));
    }

    function testSetValueThroughProxy() public {
        counter.setNumber(42);
        assertEq(counter.number(), 42);
        assertEq(counter.version(), 1);
        assertEq(counter.owner(), owner);
    }

    function testUpgradePreservesValueAndAddsFunction() public {
        // 1. Set a value through the proxy while on V1.
        counter.setNumber(42);

        // 2. Deploy V2 and upgrade the SAME proxy to it.
        CounterV2 implementationV2 = new CounterV2();
        vm.prank(owner);
        counter.upgradeToAndCall(address(implementationV2), "");

        // 3. Same proxy address, old value preserved, version is now 2.
        CounterV2 counterV2 = CounterV2(address(proxy));
        assertEq(address(counterV2), address(proxy));
        assertEq(counterV2.number(), 42);
        assertEq(counterV2.version(), 2);
        assertEq(counterV2.owner(), owner);

        // 4. The NEW function works through the same address.
        counterV2.increment();
        assertEq(counterV2.number(), 43);

        // Old functions still work too.
        counterV2.setNumber(100);
        assertEq(counterV2.number(), 100);
    }

    function testNonOwnerCannotUpgrade() public {
        CounterV2 implementationV2 = new CounterV2();
        vm.prank(stranger);
        vm.expectRevert(CounterV1.NotOwner.selector);
        counter.upgradeToAndCall(address(implementationV2), "");
    }

    function testCannotInitializeTwice() public {
        vm.expectRevert(CounterV1.AlreadyInitialized.selector);
        counter.initialize(stranger);
    }

    function testImplementationItselfIsLocked() public {
        CounterV1 implementation = new CounterV1();
        vm.expectRevert(CounterV1.AlreadyInitialized.selector);
        implementation.initialize(owner);
    }
}
