// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Escrow
/// @notice A simple escrow contract. The buyer deposits ETH, and the funds
///         are released to the seller only when the buyer confirms delivery.
///         An arbiter can resolve a dispute by releasing to the seller or
///         refunding the buyer.
contract Escrow {
    enum State {
        AWAITING_PAYMENT,
        AWAITING_DELIVERY,
        COMPLETE,
        REFUNDED
    }

    address public buyer;
    address public seller;
    address public arbiter;
    uint256 public amount;
    State public state;

    event Deposited(address indexed buyer, uint256 amount);
    event Released(address indexed seller, uint256 amount);
    event Refunded(address indexed buyer, uint256 amount);

    modifier onlyBuyer() {
        require(msg.sender == buyer, "Only buyer");
        _;
    }

    modifier onlyArbiter() {
        require(msg.sender == arbiter, "Only arbiter");
        _;
    }

    constructor(address _seller, address _arbiter) {
        require(_seller != address(0), "Invalid seller");
        require(_arbiter != address(0), "Invalid arbiter");
        buyer = msg.sender;
        seller = _seller;
        arbiter = _arbiter;
        state = State.AWAITING_PAYMENT;
    }

    /// @notice Buyer deposits the escrow amount.
    function deposit() external payable onlyBuyer {
        require(state == State.AWAITING_PAYMENT, "Already deposited");
        require(msg.value > 0, "Amount must be greater than 0");
        amount = msg.value;
        state = State.AWAITING_DELIVERY;
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Buyer confirms delivery, funds go to the seller.
    function confirmDelivery() external onlyBuyer {
        require(state == State.AWAITING_DELIVERY, "Not awaiting delivery");
        state = State.COMPLETE;
        (bool success,) = payable(seller).call{value: amount}("");
        require(success, "Transfer to seller failed");
        emit Released(seller, amount);
    }

    /// @notice Arbiter resolves a dispute in favour of the seller.
    function releaseToSeller() external onlyArbiter {
        require(state == State.AWAITING_DELIVERY, "Not awaiting delivery");
        state = State.COMPLETE;
        (bool success,) = payable(seller).call{value: amount}("");
        require(success, "Transfer to seller failed");
        emit Released(seller, amount);
    }

    /// @notice Arbiter resolves a dispute in favour of the buyer.
    function refundBuyer() external onlyArbiter {
        require(state == State.AWAITING_DELIVERY, "Not awaiting delivery");
        state = State.REFUNDED;
        (bool success,) = payable(buyer).call{value: amount}("");
        require(success, "Refund to buyer failed");
        emit Refunded(buyer, amount);
    }
}
