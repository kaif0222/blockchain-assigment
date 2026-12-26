// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {CounterV1} from "./CounterV1.sol";

/// @title CounterV2
/// @notice Version 2 of the Counter. It inherits V1 (so the storage layout
///         stays identical and old values are preserved) and ADDS a new
///         function: increment(). After upgrading, users keep using the
///         SAME proxy address but can now call increment().
contract CounterV2 is CounterV1 {
    /// @notice New in V2: increase the stored number by 1.
    function increment() public {
        number += 1;
        emit NumberSet(number);
    }

    function version() public pure override returns (uint256) {
        return 2;
    }
}
