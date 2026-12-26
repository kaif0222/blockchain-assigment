// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ContractA
/// @notice Assignment 14: low-level call with call().
///         Contract A calls a function on contract B WITHOUT importing
///         B's interface. It hand-builds the calldata, sends it with
///         the low-level call(), checks the success flag, and decodes
///         the returned data itself.
///         Important: B's code runs in B's storage. A's storage is
///         never touched by the call.
contract ContractA {
    // A's own storage. The low-level call must NOT change this.
    uint256 public value;

    event LowLevelCallResult(address indexed target, bool success);

    /// @notice Call setValue(x) on contract B using a low-level call.
    /// @return success Whether the call succeeded.
    /// @return returnedValue The uint256 B returned (0 if call failed).
    function callSetValue(address contractB, uint256 x) public returns (bool success, uint256 returnedValue) {
        // Step 1: encode the calldata by hand.
        // "setValue(uint256)" is the function signature; its first
        // 4 bytes of hash (the selector) tell B which function to run,
        // followed by the argument x.
        bytes memory payload = abi.encodeWithSignature("setValue(uint256)", x);

        // Step 2: the low-level call itself.
        // Unlike a normal call, if B reverts this does NOT revert A.
        // Instead it returns success = false and the revert data.
        bytes memory returnData;
        (success, returnData) = contractB.call(payload);

        // Step 3: check the success flag and decode the returned data.
        if (success && returnData.length > 0) {
            returnedValue = abi.decode(returnData, (uint256));
        }

        emit LowLevelCallResult(contractB, success);
    }

    /// @notice Call a function on B that always reverts.
    ///         A survives: success comes back false, nothing reverts here.
    function callRevertingFunction(address contractB) public returns (bool success) {
        bytes memory payload = abi.encodeWithSignature("alwaysReverts()");
        (success,) = contractB.call(payload);
        emit LowLevelCallResult(contractB, success);
    }

    /// @notice Call a function that does not exist on B.
    ///         B has no fallback, so the call fails with success = false.
    function callNonExistentFunction(address contractB) public returns (bool success) {
        bytes memory payload = abi.encodeWithSignature("thisFunctionDoesNotExist()");
        (success,) = contractB.call(payload);
        emit LowLevelCallResult(contractB, success);
    }
}
