// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Client} from "../../src/Client.sol";
import {IRouterClient, ICCIPReceiver} from "../../src/IRouterClient.sol";
import {CCIPToken} from "../../src/CCIPToken.sol";

/// @title MockRouter
/// @notice Local stand-in for Chainlink's CCIP Router + network.
///         On real testnets, ccipSend() locks/burns tokens on the source
///         chain, Chainlink's network carries the message, and the
///         destination Router delivers it minutes later. Here everything
///         happens in one transaction so it can be unit tested:
///         tokens are pulled into this router (locked on "source"),
///         a messageId is generated, and the message is delivered
///         straight to the registered receiver ("destination").
contract MockRouter is IRouterClient {
    uint256 public constant FEE = 0.01 ether;
    uint64 public constant SOURCE_CHAIN_SELECTOR = 111; // pretend source chain

    uint256 private _nonce;
    mapping(uint64 => address) public receivers; // dest selector -> receiver

    event MessageSent(bytes32 indexed messageId, uint64 destinationChainSelector);

    error InsufficientFee();
    error UnsupportedChain(uint64 destinationChainSelector);

    /// @notice Tell the mock which receiver contract lives on a chain.
    function setReceiver(uint64 chainSelector, address receiver) external {
        receivers[chainSelector] = receiver;
    }

    function getFee(uint64, Client.EVM2AnyMessage memory) external pure returns (uint256) {
        return FEE;
    }

    function ccipSend(uint64 destinationChainSelector, Client.EVM2AnyMessage memory message)
        external
        payable
        returns (bytes32 messageId)
    {
        if (msg.value < FEE) revert InsufficientFee();
        address receiver = receivers[destinationChainSelector];
        if (receiver == address(0)) revert UnsupportedChain(destinationChainSelector);

        // Lock the bridged tokens in the router (source-chain side).
        for (uint256 i = 0; i < message.tokenAmounts.length; i++) {
            CCIPToken(message.tokenAmounts[i].token)
                .transferFrom(msg.sender, address(this), message.tokenAmounts[i].amount);
        }

        messageId = keccak256(abi.encodePacked(block.chainid, _nonce++, msg.sender, destinationChainSelector));
        emit MessageSent(messageId, destinationChainSelector);

        // Deliver to the destination receiver (destination-chain side).
        Client.Any2EVMMessage memory incoming = Client.Any2EVMMessage({
            messageId: messageId,
            sourceChainSelector: SOURCE_CHAIN_SELECTOR,
            sender: abi.encode(msg.sender),
            data: message.data,
            destTokenAmounts: message.tokenAmounts
        });
        ICCIPReceiver(receiver).ccipReceive(incoming);
    }
}
