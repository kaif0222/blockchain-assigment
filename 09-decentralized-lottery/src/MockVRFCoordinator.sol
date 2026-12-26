// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IVRFCoordinator, IVRFConsumer} from "./ChainlinkInterfaces.sol";

/// @title MockVRFCoordinator
/// @notice Local stand-in for the Chainlink VRF coordinator, for tests and
///         Anvil only. Real VRF generates the random number off-chain with
///         a cryptographic proof; here the test simply supplies a word.
contract MockVRFCoordinator is IVRFCoordinator {
    uint256 public nextRequestId = 1;
    mapping(uint256 => address) public consumerOf;

    event RandomWordsRequested(uint256 indexed requestId, address indexed consumer);
    event RandomWordsFulfilled(uint256 indexed requestId, uint256 randomWord);

    /// @notice Called by the lottery to start a draw. Returns a request ID.
    function requestRandomWords() external returns (uint256 requestId) {
        requestId = nextRequestId;
        nextRequestId++;
        consumerOf[requestId] = msg.sender;
        emit RandomWordsRequested(requestId, msg.sender);
    }

    /// @notice Deliver the "random" word to the lottery that asked for it.
    ///         In tests we choose the word, so we can predict the winner:
    ///         winner = players[word % players.length].
    function fulfillRandomWords(uint256 requestId, uint256 randomWord) external {
        address consumer = consumerOf[requestId];
        require(consumer != address(0), "Unknown request");
        delete consumerOf[requestId];

        uint256[] memory words = new uint256[](1);
        words[0] = randomWord;
        IVRFConsumer(consumer).rawFulfillRandomWords(requestId, words);

        emit RandomWordsFulfilled(requestId, randomWord);
    }
}
