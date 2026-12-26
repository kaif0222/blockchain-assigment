// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Logic (contract B)
/// @notice Assignment 15: delegatecall.
///         This contract holds the CODE. When contract A delegatecalls
///         into it, this code runs but writes into A's storage, and
///         msg.sender / msg.value stay as the original caller's.
///         WARNING: storage layout must match contract A exactly,
///         slot by slot, or the wrong variables get overwritten.
contract Logic {
    // Storage layout — slot 0, 1, 2. Contract A declares the SAME
    // variables in the SAME order. That match is what makes
    // delegatecall safe here.
    uint256 public num; // slot 0
    address public sender; // slot 1
    uint256 public value; // slot 2

    /// @notice Record the number, who called, and how much ETH came.
    ///         Run directly: writes Logic's storage, sender = caller.
    ///         Run via delegatecall from A: writes A's storage,
    ///         sender = whoever called A (NOT A's address).
    function setVars(uint256 newNum) public payable {
        num = newNum;
        sender = msg.sender;
        value = msg.value;
    }
}
