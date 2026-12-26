// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Client} from "./Client.sol";

/// @title IRouterClient (minimal local version)
/// @notice The two functions of Chainlink's CCIP Router we use:
///         quote the fee, then send the cross-chain message.
///         Locally MockRouter implements this; on Sepolia / Fuji etc.
///         Chainlink's real Router contract does.
interface IRouterClient {
    function getFee(uint64 destinationChainSelector, Client.EVM2AnyMessage memory message)
        external
        view
        returns (uint256 fee);

    function ccipSend(uint64 destinationChainSelector, Client.EVM2AnyMessage memory message)
        external
        payable
        returns (bytes32 messageId);
}

/// @notice Implemented by contracts that receive CCIP messages.
interface ICCIPReceiver {
    function ccipReceive(Client.Any2EVMMessage memory message) external;
}
