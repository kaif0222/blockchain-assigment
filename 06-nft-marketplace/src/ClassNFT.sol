// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ClassNFT
/// @notice A simple ERC-721 NFT collection, written from scratch.
///         Only the marketplace (the "minter") is allowed to mint new NFTs,
///         so nobody can get an NFT without paying.
contract ClassNFT {
    string public name;
    string public symbol;

    address public owner; // deployer, can set the minter
    address public minter; // the marketplace contract
    uint256 public nextTokenId = 1; // first minted NFT gets ID 1

    mapping(uint256 => address) public ownerOf;
    mapping(address => uint256) public balanceOf;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);

    constructor(string memory _name, string memory _symbol) {
        name = _name;
        symbol = _symbol;
        owner = msg.sender;
    }

    /// @notice Tell this NFT which contract may mint (the marketplace).
    function setMinter(address _minter) external {
        require(msg.sender == owner, "Only owner can set minter");
        minter = _minter;
    }

    /// @notice Mint ONE brand-new NFT to `to` and return its token ID.
    function mint(address to) external returns (uint256 tokenId) {
        require(msg.sender == minter, "Only marketplace can mint");
        tokenId = nextTokenId;
        nextTokenId++;
        ownerOf[tokenId] = to;
        balanceOf[to]++;
        emit Transfer(address(0), to, tokenId);
    }
}
