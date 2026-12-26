// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title FundMe
/// @notice Assignment 03: a simple crowdfunding contract.
///         Anyone can contribute ETH with fund(). Every contribution is
///         recorded per address. Only the owner (the deployer) can
///         withdraw everything, which also resets the records.
contract FundMe {
    // The owner is set once, at deployment, and can never change.
    address public immutable i_owner;

    // How much each address has contributed in total.
    mapping(address => uint256) public addressToAmountFunded;

    // List of everyone who has funded (each address appears once).
    address[] public funders;

    event Funded(address indexed funder, uint256 amount);
    event Withdrawn(address indexed owner, uint256 amount);

    error FundMe__NotOwner();
    error FundMe__ZeroContribution();
    error FundMe__WithdrawFailed();

    constructor() {
        i_owner = msg.sender;
    }

    /// @notice Contribute ETH to the contract.
    ///         msg.value is the amount of ETH sent with the call.
    function fund() public payable {
        if (msg.value == 0) revert FundMe__ZeroContribution();

        // First-time funders join the list; repeat funders do not,
        // so the array never contains duplicates.
        if (addressToAmountFunded[msg.sender] == 0) {
            funders.push(msg.sender);
        }
        addressToAmountFunded[msg.sender] += msg.value;

        emit Funded(msg.sender, msg.value);
    }

    /// @notice Withdraw the whole balance to the owner and reset records.
    ///         Only the owner can call this.
    function withdraw() public {
        if (msg.sender != i_owner) revert FundMe__NotOwner();

        // Reset every funder's recorded amount, then clear the list.
        for (uint256 i = 0; i < funders.length; i++) {
            addressToAmountFunded[funders[i]] = 0;
        }
        funders = new address[](0);

        // Send the entire balance to the owner.
        uint256 amount = address(this).balance;
        (bool success,) = payable(i_owner).call{value: amount}("");
        if (!success) revert FundMe__WithdrawFailed();

        emit Withdrawn(i_owner, amount);
    }

    /// @notice How many unique funders there are.
    function getFundersCount() public view returns (uint256) {
        return funders.length;
    }

    // If someone sends ETH directly to the contract address (no function
    // call), receive() runs and treats it as a contribution.
    receive() external payable {
        fund();
    }

    // If someone calls a function that does not exist (with ETH attached),
    // fallback() runs and also treats it as a contribution.
    fallback() external payable {
        fund();
    }
}
