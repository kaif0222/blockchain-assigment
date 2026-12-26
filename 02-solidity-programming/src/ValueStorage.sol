// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ValueStorage
/// @notice Assignment 02: the smallest useful smart contract.
///         It stores one number on-chain. Anyone can update it with a
///         transaction (setValue), and anyone can read it for free
///         with a view call (getValue).
contract ValueStorage {
    // The stored value. It lives in the contract's storage on-chain,
    // so it stays there forever until someone changes it.
    uint256 private s_value;

    // Emitted every time the value changes. Events are written into
    // the transaction's logs, so apps and websites can watch for them.
    event ValueChanged(uint256 oldValue, uint256 newValue, address updatedBy);

    /// @notice Store a new value. This is a TRANSACTION: it changes
    ///         state, costs gas, and is recorded on-chain.
    /// @param newValue The value to store.
    function setValue(uint256 newValue) public {
        uint256 oldValue = s_value;
        s_value = newValue;
        emit ValueChanged(oldValue, newValue, msg.sender);
    }

    /// @notice Read the stored value. This is a VIEW function: it only
    ///         reads state, changes nothing, and costs no gas when
    ///         called off-chain (eth_call).
    /// @return The currently stored value.
    function getValue() public view returns (uint256) {
        return s_value;
    }
}
