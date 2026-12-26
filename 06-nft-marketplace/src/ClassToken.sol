// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ClassToken
/// @notice A simple ERC-20 payment token for the class minting marketplace.
///         Written from scratch (no OpenZeppelin) so every line is easy to explain.
///         18 decimals, so 5 tokens = 5 * 10^18 = 5e18 in code.
contract ClassToken {
    string public name;
    string public symbol;
    uint8 public decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Approval(address indexed owner, address indexed spender, uint256 amount);

    /// @notice The whole initial supply is minted to the deployer.
    constructor(string memory _name, string memory _symbol, uint256 initialSupply) {
        name = _name;
        symbol = _symbol;
        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;
        emit Transfer(address(0), msg.sender, initialSupply);
    }

    /// @notice Send tokens from yourself to someone else.
    function transfer(address to, uint256 amount) external returns (bool) {
        require(to != address(0), "Cannot send to zero address");
        require(balanceOf[msg.sender] >= amount, "Not enough tokens");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    /// @notice Allow `spender` to take up to `amount` of your tokens.
    ///         The marketplace needs this approval before it can charge you.
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    /// @notice Move tokens from `from` to `to` using an earlier approval.
    ///         This is what the marketplace calls inside buyNFT().
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(to != address(0), "Cannot send to zero address");
        require(balanceOf[from] >= amount, "Not enough tokens");
        require(allowance[from][msg.sender] >= amount, "Not approved for this amount");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}
