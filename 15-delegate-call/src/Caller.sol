// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Caller (contract A)
/// @notice Assignment 15: delegatecall.
///         A borrows B's (Logic's) code and runs it against A's own
///         storage. This is the mechanism behind upgradeable proxies:
///         keep the storage and address, swap the logic contract.
contract Caller {
    // Storage layout MUST match Logic exactly:
    // slot 0 = num, slot 1 = sender, slot 2 = value.
    uint256 public num; // slot 0
    address public sender; // slot 1
    uint256 public value; // slot 2

    event DelegateCallResult(address indexed logic, bool success);

    /// @notice Run Logic.setVars(newNum) via delegatecall.
    ///         Effects:
    ///         - A's num/sender/value are updated (A's storage)
    ///         - Logic's storage is NOT touched
    ///         - sender recorded = the original caller of A
    ///         - any ETH sent stays in A
    function delegateSetVars(address logic, uint256 newNum) public payable returns (bool success) {
        bytes memory payload = abi.encodeWithSignature("setVars(uint256)", newNum);

        // delegatecall: run logic's code, in THIS contract's context.
        (success,) = logic.delegatecall(payload);
        require(success, "Delegatecall failed");

        emit DelegateCallResult(logic, success);
    }

    /// @notice For comparison: the same function via a normal call.
    ///         Now Logic's storage is updated and sender = A's address.
    function callSetVars(address logic, uint256 newNum) public payable returns (bool success) {
        bytes memory payload = abi.encodeWithSignature("setVars(uint256)", newNum);
        (success,) = logic.call{value: msg.value}(payload);
        require(success, "Call failed");
    }

    // So the contract can hold ETH sent with delegateSetVars.
    receive() external payable {}
}
