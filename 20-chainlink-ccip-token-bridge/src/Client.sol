// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Client (minimal local version of Chainlink CCIP's Client library)
/// @notice The message shapes CCIP uses. On a real network these structs
///         are provided by Chainlink's CCIP contracts; here we define the
///         same shapes locally so the flow can be tested without testnets.
library Client {
    /// @notice One token + amount being bridged.
    struct EVMTokenAmount {
        address token;
        uint256 amount;
    }

    /// @notice Message sent FROM this chain TO another chain.
    struct EVM2AnyMessage {
        bytes receiver; // abi.encode(receiver contract on destination)
        bytes data; // arbitrary data, here abi.encode(final recipient)
        EVMTokenAmount[] tokenAmounts;
        address feeToken; // address(0) = pay the CCIP fee in native ETH
        bytes extraArgs;
    }

    /// @notice Message received ON this chain FROM another chain.
    struct Any2EVMMessage {
        bytes32 messageId;
        uint64 sourceChainSelector;
        bytes sender; // abi.encode(sender contract on source chain)
        bytes data;
        EVMTokenAmount[] destTokenAmounts;
    }
}
