// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ContractA} from "../src/ContractA.sol";
import {ContractB} from "../src/ContractB.sol";

contract LowLevelCallTest is Test {
    ContractA contractA;
    ContractB contractB;

    function setUp() public {
        contractA = new ContractA();
        contractB = new ContractB();
    }

    /// @notice Main spec flow: A calls B via low-level call, checks the
    ///         success flag, reads the returned data, and the storage
    ///         update happens in B — not in A.
    function testLowLevelCallUpdatesBStorage() public {
        (bool success, uint256 returnedValue) = contractA.callSetValue(address(contractB), 42);

        // Success flag and returned data:
        assertTrue(success);
        assertEq(returnedValue, 42);

        // B's storage shows where the update happened:
        assertEq(contractB.value(), 42);
        // Inside B, msg.sender was contract A:
        assertEq(contractB.lastCaller(), address(contractA));

        // A's own storage is unchanged:
        assertEq(contractA.value(), 0);
    }

    function testLowLevelCallTwice() public {
        contractA.callSetValue(address(contractB), 10);
        (bool success, uint256 returnedValue) = contractA.callSetValue(address(contractB), 20);

        assertTrue(success);
        assertEq(returnedValue, 20);
        assertEq(contractB.value(), 20);
        assertEq(contractA.value(), 0);
    }

    /// @notice Failing call case: B reverts, but A does not.
    ///         The success flag comes back false and A handles it.
    function testRevertingCallReturnsFalse() public {
        bool success = contractA.callRevertingFunction(address(contractB));
        assertFalse(success);

        // B's storage untouched by the failed call:
        assertEq(contractB.value(), 0);
    }

    /// @notice Failing call case: function does not exist on B.
    function testNonExistentFunctionReturnsFalse() public {
        bool success = contractA.callNonExistentFunction(address(contractB));
        assertFalse(success);
        assertEq(contractB.value(), 0);
    }
}
