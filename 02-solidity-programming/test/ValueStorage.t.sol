// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ValueStorage} from "../src/ValueStorage.sol";

contract ValueStorageTest is Test {
    ValueStorage public valueStorage;
    address public user = makeAddr("user");

    // We re-declare the event so vm.expectEmit can compare against it.
    event ValueChanged(uint256 oldValue, uint256 newValue, address updatedBy);

    function setUp() public {
        valueStorage = new ValueStorage();
    }

    /// A fresh contract starts with the default value 0.
    function testInitialValueIsZero() public view {
        assertEq(valueStorage.getValue(), 0);
    }

    /// setValue updates the stored value, and getValue reads it back.
    function testSetValueUpdatesValue() public {
        valueStorage.setValue(42);
        assertEq(valueStorage.getValue(), 42);
    }

    /// Updating again overwrites the previous value.
    function testSetValueOverwritesPreviousValue() public {
        valueStorage.setValue(42);
        valueStorage.setValue(7);
        assertEq(valueStorage.getValue(), 7);
    }

    /// setValue emits ValueChanged with the old value, the new value,
    /// and the address that made the change.
    function testSetValueEmitsValueChanged() public {
        valueStorage.setValue(10);

        // The next call must emit exactly this event.
        vm.expectEmit(true, true, true, true);
        emit ValueChanged(10, 99, user);

        vm.prank(user);
        valueStorage.setValue(99);
    }
}
