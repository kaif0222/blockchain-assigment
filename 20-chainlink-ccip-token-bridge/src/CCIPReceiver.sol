// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Client} from "./Client.sol";
import {ICCIPReceiver} from "./IRouterClient.sol";
import {CCIPToken} from "./CCIPToken.sol";

/// @title CCIPReceiver
/// @notice Destination-chain side of the bridge. Only the CCIP Router may
///         call ccipReceive(). When a message arrives, the recipient
///         (encoded in the message data by the sender) is credited by
///         minting the destination token. This contract owns the
///         destination token, so it is the only minter.
contract CCIPReceiver is ICCIPReceiver {
    address public immutable router;
    CCIPToken public immutable token;

    bytes32 public lastMessageId;
    uint256 public messagesReceived;

    event MessageReceived(bytes32 indexed messageId, uint64 sourceChainSelector, address recipient, uint256 amount);

    error OnlyRouter();

    constructor(address _router, address _token) {
        router = _router;
        token = CCIPToken(_token);
    }

    function ccipReceive(Client.Any2EVMMessage memory message) external {
        if (msg.sender != router) revert OnlyRouter();

        address recipient = abi.decode(message.data, (address));
        uint256 amount = message.destTokenAmounts[0].amount;

        token.mint(recipient, amount);

        lastMessageId = message.messageId;
        messagesReceived++;
        emit MessageReceived(message.messageId, message.sourceChainSelector, recipient, amount);
    }
}
