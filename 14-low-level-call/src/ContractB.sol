// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ContractB
/// @notice Assignment 14: the contract being called.
///         It stores a value and remembers who called it, so tests can
///         prove WHERE the storage update happened (here in B, not in A).
contract ContractB {
    uint256 public value;
    address public lastCaller;

    event ValueSet(address indexed caller, uint256 newValue);

    /// @notice Set the stored value and return it.
    ///         When A calls this through a low-level call, msg.sender
    ///         here is contract A's address.
    function setValue(uint256 newValue) public returns (uint256) {
        value = newValue;
        lastCaller = msg.sender;
        emit ValueSet(msg.sender, newValue);
        return newValue;
    }

    /// @notice A function that always reverts, to demonstrate how a
    ///         low-level call reports failure instead of reverting A.
    function alwaysReverts() public pure returns (uint256) {
        revert("ContractB always reverts");
    }
}
