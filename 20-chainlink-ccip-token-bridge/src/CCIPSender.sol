// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Client} from "./Client.sol";
import {IRouterClient} from "./IRouterClient.sol";
import {CCIPToken} from "./CCIPToken.sol";

/// @title CCIPSender
/// @notice Source-chain side of the bridge. The user approves this
///         contract for the tokens, then sendTokens() pulls them in,
///         approves the CCIP Router, pays the CCIP fee in ETH, and calls
///         ccipSend(). The returned messageId identifies the transfer
///         (on real networks you track it on the CCIP Explorer).
contract CCIPSender {
    IRouterClient public immutable router;

    event TokensSent(
        bytes32 indexed messageId,
        uint64 destinationChainSelector,
        address receiver,
        address token,
        uint256 amount,
        address recipient,
        uint256 fee
    );

    error InsufficientFee(uint256 required, uint256 provided);
    error RefundFailed();

    constructor(address _router) {
        router = IRouterClient(_router);
    }

    function sendTokens(
        uint64 destinationChainSelector,
        address receiver,
        address token,
        uint256 amount,
        address recipient
    ) external payable returns (bytes32 messageId) {
        // Pull the tokens from the user into this contract.
        CCIPToken(token).transferFrom(msg.sender, address(this), amount);
        // Let the Router pull them from here (lock/burn on source chain).
        CCIPToken(token).approve(address(router), amount);

        Client.EVMTokenAmount[] memory tokenAmounts = new Client.EVMTokenAmount[](1);
        tokenAmounts[0] = Client.EVMTokenAmount({token: token, amount: amount});

        Client.EVM2AnyMessage memory message = Client.EVM2AnyMessage({
            receiver: abi.encode(receiver),
            data: abi.encode(recipient), // who gets the tokens over there
            tokenAmounts: tokenAmounts,
            feeToken: address(0), // pay fee in native ETH
            extraArgs: ""
        });

        uint256 fee = router.getFee(destinationChainSelector, message);
        if (msg.value < fee) revert InsufficientFee(fee, msg.value);

        messageId = router.ccipSend{value: fee}(destinationChainSelector, message);

        emit TokensSent(messageId, destinationChainSelector, receiver, token, amount, recipient, fee);

        // Refund any ETH sent above the fee.
        if (msg.value > fee) {
            (bool success,) = payable(msg.sender).call{value: msg.value - fee}("");
            if (!success) revert RefundFailed();
        }
    }
}
