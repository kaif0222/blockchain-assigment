// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title AggregatorV3Interface (minimal local version)
/// @notice The part of Chainlink's price feed interface we need.
///         A real ETH/USD feed on Sepolia answers the same way;
///         locally we use MockV3Aggregator instead.
interface AggregatorV3Interface {
    function decimals() external view returns (uint8);

    function latestRoundData()
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound);
}
