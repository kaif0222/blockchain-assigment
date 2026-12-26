// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MultiSigWallet
/// @notice A wallet owned by 3 owners. Sending a payment needs approvals
///         from 2 DISTINCT owners:
///         1. An owner submits a payment: submitTransaction(to, value).
///         2. Owners approve it: approveTransaction(txId).
///            Approving twice with the same owner does not count.
///         3. With 2 approvals, executeTransaction(txId) sends the ETH.
///            With only 1 approval, executing reverts.
///         4. A completed payment can never execute again.
contract MultiSigWallet {
    address[3] public owners;
    mapping(address => bool) public isOwner;

    /// @notice Approvals needed to execute: 2 out of 3 owners.
    uint256 public constant REQUIRED_APPROVALS = 2;

    struct Transaction {
        address to;
        uint256 value;
        bool executed;
        uint256 approvals;
    }

    Transaction[] public transactions;

    /// @notice txId => owner => has this owner already approved?
    mapping(uint256 => mapping(address => bool)) public hasApproved;

    event TransactionSubmitted(uint256 indexed txId, address indexed to, uint256 value);
    event TransactionApproved(uint256 indexed txId, address indexed owner);
    event TransactionExecuted(uint256 indexed txId, address indexed to, uint256 value);
    event Deposit(address indexed from, uint256 amount);

    modifier onlyOwner() {
        require(isOwner[msg.sender], "Not an owner");
        _;
    }

    /// @notice Exactly 3 different owners, none of them the zero address.
    constructor(address[3] memory _owners) {
        for (uint256 i = 0; i < 3; i++) {
            require(_owners[i] != address(0), "Owner cannot be zero address");
            require(!isOwner[_owners[i]], "Owners must be distinct");
            isOwner[_owners[i]] = true;
            owners[i] = _owners[i];
        }
    }

    /// @notice The wallet can receive ETH.
    receive() external payable {
        emit Deposit(msg.sender, msg.value);
    }

    /// @notice Propose a payment. Only an owner can submit.
    /// @return txId The ID of the new transaction (0, 1, 2, ...).
    function submitTransaction(address to, uint256 value) external onlyOwner returns (uint256 txId) {
        require(to != address(0), "Cannot pay zero address");
        txId = transactions.length;
        transactions.push(Transaction({to: to, value: value, executed: false, approvals: 0}));
        emit TransactionSubmitted(txId, to, value);
    }

    /// @notice Approve a proposed payment. Each owner counts once:
    ///         approving again with the same owner reverts.
    function approveTransaction(uint256 txId) external onlyOwner {
        Transaction storage txn = transactions[txId];
        require(!txn.executed, "Already executed");
        require(!hasApproved[txId][msg.sender], "Already approved by you");

        hasApproved[txId][msg.sender] = true;
        txn.approvals++;
        emit TransactionApproved(txId, msg.sender);
    }

    /// @notice Send the payment. Needs at least 2 distinct approvals;
    ///         1 approval is not enough, and it can only run once.
    function executeTransaction(uint256 txId) external onlyOwner {
        Transaction storage txn = transactions[txId];
        require(!txn.executed, "Already executed");
        require(txn.approvals >= REQUIRED_APPROVALS, "Need 2 approvals");

        // Mark executed BEFORE sending, so it can never run twice.
        txn.executed = true;

        (bool success,) = payable(txn.to).call{value: txn.value}("");
        require(success, "Payment failed");

        emit TransactionExecuted(txId, txn.to, txn.value);
    }

    function getTransactionCount() external view returns (uint256) {
        return transactions.length;
    }
}
