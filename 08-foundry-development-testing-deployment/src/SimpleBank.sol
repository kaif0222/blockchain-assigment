// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title SimpleBank
/// @notice A tiny bank used to practise the full Foundry workflow:
///         build -> test -> deploy to Anvil -> read/write state with Cast
///         -> deploy to a testnet. Users deposit ETH and withdraw it back.
contract SimpleBank {
    /// @notice How much ETH each user has in the bank.
    mapping(address => uint256) public balances;

    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);

    /// @notice Put ETH into the bank. Send ETH along with the call.
    function deposit() external payable {
        require(msg.value > 0, "Deposit must be more than 0");
        balances[msg.sender] += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Take `amount` wei of your ETH back out of the bank.
    function withdraw(uint256 amount) external {
        require(balances[msg.sender] >= amount, "Not enough balance");
        balances[msg.sender] -= amount;
        (bool success,) = payable(msg.sender).call{value: amount}("");
        require(success, "ETH transfer failed");
        emit Withdrawn(msg.sender, amount);
    }

    /// @notice Read a user's bank balance (handy for `cast call`).
    function getBalance(address user) external view returns (uint256) {
        return balances[user];
    }
}
