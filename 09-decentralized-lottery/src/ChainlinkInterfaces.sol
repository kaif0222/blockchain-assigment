// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Minimal local version of Chainlink Automation's interface.
///         On a real network, Chainlink keeper nodes call checkUpkeep()
///         off-chain; when it returns true they call performUpkeep().
interface AutomationCompatibleInterface {
    function checkUpkeep(bytes calldata checkData) external view returns (bool upkeepNeeded, bytes memory performData);

    function performUpkeep(bytes calldata performData) external;
}

/// @notice Minimal local version of the Chainlink VRF coordinator.
///         The lottery asks it for a random number; later the coordinator
///         calls the lottery back with the result (fulfillRandomWords).
interface IVRFCoordinator {
    function requestRandomWords() external returns (uint256 requestId);
}

/// @notice What the coordinator calls on the consumer (our lottery).
interface IVRFConsumer {
    function rawFulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) external;
}
