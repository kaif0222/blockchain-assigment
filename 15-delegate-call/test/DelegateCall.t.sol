// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Caller} from "../src/Caller.sol";
import {Logic} from "../src/Logic.sol";

contract DelegateCallTest is Test {
    Caller contractA;
    Logic logicB;
    address user = makeAddr("user");

    function setUp() public {
        contractA = new Caller();
        logicB = new Logic();
        vm.deal(user, 10 ether);
    }

    /// @notice Main spec flow: A delegatecalls B's code.
    ///         A's storage changes, B's does not, and the recorded
    ///         sender is the original user — not contract A.
    function testDelegateCallWritesAStorage() public {
        vm.prank(user);
        contractA.delegateSetVars{value: 1 ether}(address(logicB), 42);

        // A's stored values (compare both contracts):
        assertEq(contractA.num(), 42);
        assertEq(contractA.sender(), user); // original caller preserved
        assertEq(contractA.value(), 1 ether);

        // B's storage is completely unchanged:
        assertEq(logicB.num(), 0);
        assertEq(logicB.sender(), address(0));
        assertEq(logicB.value(), 0);

        // The ETH stayed in A:
        assertEq(address(contractA).balance, 1 ether);
        assertEq(address(logicB).balance, 0);
    }

    /// @notice Contrast with a normal call: B's storage changes and
    ///         B sees A as msg.sender.
    function testNormalCallWritesBStorage() public {
        vm.prank(user);
        contractA.callSetVars{value: 1 ether}(address(logicB), 42);

        // B's storage updated, sender = contract A:
        assertEq(logicB.num(), 42);
        assertEq(logicB.sender(), address(contractA));
        assertEq(logicB.value(), 1 ether);

        // A's storage unchanged, ETH moved to B:
        assertEq(contractA.num(), 0);
        assertEq(address(logicB).balance, 1 ether);
        assertEq(address(contractA).balance, 0);
    }

    /// @notice Calling Logic directly works normally on its own storage.
    function testDirectCallOnLogic() public {
        vm.prank(user);
        logicB.setVars{value: 2 ether}(7);

        assertEq(logicB.num(), 7);
        assertEq(logicB.sender(), user);
        assertEq(logicB.value(), 2 ether);
    }
}
