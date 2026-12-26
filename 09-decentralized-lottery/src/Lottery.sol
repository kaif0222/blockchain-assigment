// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {MockUSDC} from "./MockUSDC.sol";
import {AutomationCompatibleInterface, IVRFCoordinator} from "./ChainlinkInterfaces.sol";

/// @title Lottery (decentralized lottery)
/// @notice How a round works:
///         1. Players enter by paying the USDC entry fee (enterLottery).
///         2. After the entry period, Chainlink Automation sees
///            checkUpkeep() == true and calls performUpkeep().
///         3. performUpkeep() asks Chainlink VRF for a random number.
///         4. VRF calls back rawFulfillRandomWords(); the winner is
///            players[randomWord % players.length] and gets the whole pot.
///         5. The lottery resets and the next round opens automatically.
contract Lottery is AutomationCompatibleInterface {
    enum State {
        Open, // players can enter
        Calculating // draw in progress, waiting for VRF
    }

    MockUSDC public usdc;
    IVRFCoordinator public coordinator;

    uint256 public entranceFee; // in USDC units (6 decimals): 10 USDC = 10e6
    uint256 public interval; // seconds the entry period stays open
    uint256 public lastTimestamp; // when the current round started
    uint256 public round = 1;
    State public state;
    address public recentWinner;

    address[] public players;

    event LotteryEntered(address indexed player, uint256 indexed round);
    event DrawStarted(uint256 indexed round, uint256 requestId);
    event WinnerPicked(address indexed winner, uint256 prize, uint256 indexed round);

    constructor(address _usdc, address _coordinator, uint256 _entranceFee, uint256 _interval) {
        usdc = MockUSDC(_usdc);
        coordinator = IVRFCoordinator(_coordinator);
        entranceFee = _entranceFee;
        interval = _interval;
        lastTimestamp = block.timestamp;
        state = State.Open;
    }

    /// @notice Enter the current round. Approve the lottery for the
    ///         entrance fee first, then call this.
    function enterLottery() external {
        require(state == State.Open, "Lottery is not open");
        bool paid = usdc.transferFrom(msg.sender, address(this), entranceFee);
        require(paid, "Entry fee payment failed");
        players.push(msg.sender);
        emit LotteryEntered(msg.sender, round);
    }

    /// @notice Chainlink Automation pattern: keepers ask "is it time?"
    ///         True only when the entry period has ended, at least one
    ///         player entered, and the lottery is still open.
    function checkUpkeep(bytes calldata) external view override returns (bool upkeepNeeded, bytes memory) {
        bool timePassed = (block.timestamp - lastTimestamp) >= interval;
        bool hasPlayers = players.length > 0;
        bool isOpen = state == State.Open;
        upkeepNeeded = timePassed && hasPlayers && isOpen;
        return (upkeepNeeded, "");
    }

    /// @notice Chainlink Automation pattern: keepers call this to start
    ///         the draw. It asks VRF for randomness; the winner is picked
    ///         later in the callback, not here.
    function performUpkeep(bytes calldata) external override {
        (bool upkeepNeeded,) = this.checkUpkeep("");
        require(upkeepNeeded, "Upkeep not needed yet");

        state = State.Calculating;
        uint256 requestId = coordinator.requestRandomWords();
        emit DrawStarted(round, requestId);
    }

    /// @notice VRF callback: only the coordinator may call this.
    ///         Picks the winner, pays the whole USDC pot, resets the round.
    function rawFulfillRandomWords(uint256, uint256[] calldata randomWords) external {
        require(msg.sender == address(coordinator), "Only VRF coordinator");
        require(state == State.Calculating, "No draw in progress");

        uint256 winnerIndex = randomWords[0] % players.length;
        address winner = players[winnerIndex];
        uint256 prize = usdc.balanceOf(address(this));

        // Reset first, then pay (checks-effects-interactions).
        recentWinner = winner;
        players = new address[](0);
        state = State.Open;
        lastTimestamp = block.timestamp;
        uint256 finishedRound = round;
        round++;

        require(usdc.transfer(winner, prize), "Prize transfer failed");
        emit WinnerPicked(winner, prize, finishedRound);
    }

    function getPlayersCount() external view returns (uint256) {
        return players.length;
    }

    function getPot() external view returns (uint256) {
        return usdc.balanceOf(address(this));
    }
}
