// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {UUPSUpgradeable} from "./UUPSUpgradeable.sol";

/// @title CounterV1
/// @notice Version 1 of a Counter that lives behind a UUPS proxy.
///         Upgradeable contracts cannot use a normal constructor for
///         setup (the constructor would run on the implementation, not
///         the proxy), so we use an initialize() function instead.
contract CounterV1 is UUPSUpgradeable {
    // Storage layout. V2 must keep these variables in the same order
    // so the proxy's stored values still line up after the upgrade.
    bool private _initialized;
    address public owner;
    uint256 public number;

    event NumberSet(uint256 newNumber);

    error AlreadyInitialized();
    error NotOwner();

    constructor() {
        // Lock the implementation itself so nobody can initialize it
        // directly. Only the proxy's copy of storage gets initialized.
        _initialized = true;
    }

    /// @notice Runs once, through the proxy, right after deployment.
    function initialize(address _owner) public {
        if (_initialized) revert AlreadyInitialized();
        _initialized = true;
        owner = _owner;
    }

    function setNumber(uint256 newNumber) public {
        number = newNumber;
        emit NumberSet(newNumber);
    }

    function version() public pure virtual returns (uint256) {
        return 1;
    }

    /// @notice Only the owner may upgrade the proxy to a new version.
    function _authorizeUpgrade(address) internal override {
        if (msg.sender != owner) revert NotOwner();
    }
}
