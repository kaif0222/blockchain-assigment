// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {BridgeToken} from "./BridgeToken.sol";

/// @title Bridge — custom cross-chain bridge (no Chainlink)
/// @notice Burn-and-mint model with an authorized backend relayer:
///         1. On the source chain the user approves the bridge and calls
///            lock(). Tokens are BURNED and a BridgeLocked event carries
///            a unique transferId.
///         2. The backend relayer watches for that event, waits for
///            confirmations, then calls release() on the destination
///            chain with the same transferId, recipient and amount.
///         3. release() MINTS the matching amount. processedTransfers
///            records every transferId so each one can be minted once
///            only — replaying it reverts.
///         Trust assumption: the relayer is trusted to relay honestly;
///         that is the trade-off vs a decentralized network like CCIP.
contract Bridge {
    BridgeToken public immutable token;
    address public owner;
    address public relayer; // authorized backend that relays transfers

    uint256 public nextTransferId = 1;
    mapping(uint256 => bool) public processedTransfers;

    event BridgeLocked(
        uint256 indexed transferId,
        address indexed sender,
        address indexed recipient,
        uint256 amount,
        uint256 destinationChainId
    );
    event BridgeReleased(uint256 indexed transferId, address indexed recipient, uint256 amount);
    event RelayerUpdated(address indexed newRelayer);

    error NotOwner();
    error NotRelayer();
    error ZeroAmount();
    error ZeroAddress();
    error TransferAlreadyProcessed(uint256 transferId);

    constructor(address _relayer) {
        owner = msg.sender;
        relayer = _relayer;
        token = new BridgeToken(); // bridge owns mint/burn rights
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    function setRelayer(address newRelayer) external onlyOwner {
        if (newRelayer == address(0)) revert ZeroAddress();
        relayer = newRelayer;
        emit RelayerUpdated(newRelayer);
    }

    /// @notice Seed initial supply on this chain (owner only, for setup).
    function mintInitial(address to, uint256 amount) external onlyOwner {
        token.mint(to, amount);
    }

    /// @notice Source-chain side: burn `amount` of the caller's tokens
    ///         (approve the bridge first) and emit the transfer event
    ///         the relayer will pick up. Returns the transferId.
    function lock(uint256 amount, address recipient, uint256 destinationChainId) external returns (uint256 transferId) {
        if (amount == 0) revert ZeroAmount();
        if (recipient == address(0)) revert ZeroAddress();

        transferId = nextTransferId++;
        token.burnFrom(msg.sender, amount);

        emit BridgeLocked(transferId, msg.sender, recipient, amount, destinationChainId);
    }

    /// @notice Destination-chain side: the authorized relayer mints the
    ///         matching amount for a confirmed source-chain burn.
    ///         Each transferId can be processed exactly once.
    function release(uint256 transferId, address recipient, uint256 amount) external {
        if (msg.sender != relayer) revert NotRelayer();
        if (processedTransfers[transferId]) {
            revert TransferAlreadyProcessed(transferId);
        }
        if (amount == 0) revert ZeroAmount();
        if (recipient == address(0)) revert ZeroAddress();

        processedTransfers[transferId] = true; // mark before minting
        token.mint(recipient, amount);

        emit BridgeReleased(transferId, recipient, amount);
    }
}
