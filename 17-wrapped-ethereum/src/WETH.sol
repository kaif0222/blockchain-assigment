// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title WETH — Wrapped Ether
/// @notice ETH itself is not an ERC-20 token, so DeFi apps cannot treat it
///         like other tokens. WETH fixes that: deposit ETH and you are
///         minted WETH 1:1 (1 ETH in = 1 WETH out). Burn WETH with
///         withdraw() and you get the same amount of ETH back.
///         The contract always holds exactly as much ETH as the total
///         WETH supply, so every WETH is backed 1:1.
contract WETH {
    string public name = "Wrapped Ether";
    string public symbol = "WETH";
    uint8 public decimals = 18;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Approval(address indexed owner, address indexed spender, uint256 amount);
    event Deposit(address indexed account, uint256 amount);
    event Withdrawal(address indexed account, uint256 amount);

    error InsufficientBalance();
    error InsufficientAllowance();
    error ZeroAddress();
    error EthTransferFailed();

    /// @notice Wrap ETH: send ETH, receive the same amount of WETH.
    function deposit() public payable {
        balanceOf[msg.sender] += msg.value;
        totalSupply += msg.value;
        emit Deposit(msg.sender, msg.value);
        emit Transfer(address(0), msg.sender, msg.value);
    }

    /// @notice Sending ETH directly to the contract also wraps it.
    receive() external payable {
        deposit();
    }

    /// @notice Unwrap: burn `amount` WETH, receive the same amount of ETH.
    function withdraw(uint256 amount) public {
        if (balanceOf[msg.sender] < amount) revert InsufficientBalance();

        // Update state BEFORE sending ETH (reentrancy safety).
        balanceOf[msg.sender] -= amount;
        totalSupply -= amount;

        emit Withdrawal(msg.sender, amount);
        emit Transfer(msg.sender, address(0), amount);

        (bool success,) = payable(msg.sender).call{value: amount}("");
        if (!success) revert EthTransferFailed();
    }

    // ---------------- ERC-20 core ----------------

    function transfer(address to, uint256 amount) public returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) public returns (bool) {
        if (spender == address(0)) revert ZeroAddress();
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        if (allowed != type(uint256).max) {
            if (allowed < amount) revert InsufficientAllowance();
            allowance[from][msg.sender] = allowed - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        if (to == address(0)) revert ZeroAddress();
        if (balanceOf[from] < amount) revert InsufficientBalance();
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
    }
}
