// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MyToken
/// @notice Assignment 04: a fungible ERC-20 token written from scratch.
///         "Fungible" means every token is identical and interchangeable,
///         like rupees or dollars — unlike an NFT, where each token is
///         unique. The whole supply is created at deployment and given
///         to the deployer.
contract MyToken {
    string public name;
    string public symbol;
    uint8 public decimals = 18; // 1 token = 10^18 smallest units, like ETH/wei
    uint256 public totalSupply;

    // How many tokens each address owns.
    mapping(address => uint256) public balanceOf;

    // allowance[owner][spender] = how many of owner's tokens spender
    // is allowed to move on the owner's behalf.
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    /// @notice Create the token with a name and symbol chosen by the
    ///         deployer. The full initial supply goes to the deployer,
    ///         who can then transfer tokens to other wallets.
    /// @param _name Token name, e.g. "My Token".
    /// @param _symbol Token symbol, e.g. "MTK".
    /// @param initialSupply Whole tokens to create (e.g. 1000 = 1000 MTK).
    constructor(string memory _name, string memory _symbol, uint256 initialSupply) {
        name = _name;
        symbol = _symbol;
        totalSupply = initialSupply * 10 ** decimals;
        balanceOf[msg.sender] = totalSupply;
        // Minting is shown as a Transfer from the zero address.
        emit Transfer(address(0), msg.sender, totalSupply);
    }

    /// @notice Send tokens from your wallet to another wallet.
    function transfer(address to, uint256 value) public returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    /// @notice Give `spender` permission to move up to `value` of your
    ///         tokens using transferFrom. This is how exchanges and
    ///         other contracts spend tokens on your behalf.
    function approve(address spender, uint256 value) public returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    /// @notice Move tokens from `from` to `to`, spending the allowance
    ///         `from` gave you with approve(). The allowance decreases
    ///         by the amount spent, and spending more than the allowance
    ///         reverts.
    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        require(allowed >= value, "ERC20: insufficient allowance");

        allowance[from][msg.sender] = allowed - value;
        _transfer(from, to, value);
        return true;
    }

    /// @dev Shared transfer logic used by transfer() and transferFrom().
    function _transfer(address from, address to, uint256 value) internal {
        require(to != address(0), "ERC20: transfer to zero address");
        require(balanceOf[from] >= value, "ERC20: insufficient balance");

        balanceOf[from] -= value;
        balanceOf[to] += value;

        emit Transfer(from, to, value);
    }
}
