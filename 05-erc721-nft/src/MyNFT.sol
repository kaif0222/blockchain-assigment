// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MyNFT
/// @notice Assignment 05: a minimal ERC-721 NFT written from scratch.
///         Unlike an ERC-20 token (assignment 04), where every token is
///         identical, each NFT here is unique: it has its own token ID,
///         its own owner, and optionally its own metadata URI (a link
///         to its image/description, usually on IPFS).
contract MyNFT {
    string public name = "My NFT";
    string public symbol = "MNFT";

    // The ID the next minted NFT will get. IDs start at 0 and count up,
    // so every NFT has a distinct ID.
    uint256 private s_nextTokenId;

    // tokenId => who owns that NFT.
    mapping(uint256 => address) private s_owners;

    // owner => how many NFTs they own.
    mapping(address => uint256) private s_balances;

    // tokenId => address approved to transfer that one NFT.
    mapping(uint256 => address) private s_tokenApprovals;

    // tokenId => metadata URI (optional).
    mapping(uint256 => string) private s_tokenURIs;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);

    /// @notice Mint a brand new NFT to `to`, with an optional metadata URI.
    /// @return tokenId The unique ID of the new NFT.
    function mint(address to, string memory uri) public returns (uint256 tokenId) {
        require(to != address(0), "ERC721: mint to zero address");

        tokenId = s_nextTokenId;
        s_nextTokenId++;

        s_owners[tokenId] = to;
        s_balances[to] += 1;
        s_tokenURIs[tokenId] = uri;

        // Minting is shown as a Transfer from the zero address.
        emit Transfer(address(0), to, tokenId);
    }

    /// @notice Who owns this NFT? Reverts if the NFT does not exist.
    function ownerOf(uint256 tokenId) public view returns (address) {
        address owner = s_owners[tokenId];
        require(owner != address(0), "ERC721: token does not exist");
        return owner;
    }

    /// @notice How many NFTs does this address own?
    function balanceOf(address owner) public view returns (uint256) {
        require(owner != address(0), "ERC721: balance of zero address");
        return s_balances[owner];
    }

    /// @notice The metadata URI stored for this NFT (may be empty).
    function tokenURI(uint256 tokenId) public view returns (string memory) {
        require(s_owners[tokenId] != address(0), "ERC721: token does not exist");
        return s_tokenURIs[tokenId];
    }

    /// @notice Approve `to` to transfer this one NFT on your behalf.
    ///         Only the NFT's owner can approve.
    function approve(address to, uint256 tokenId) public {
        address owner = ownerOf(tokenId);
        require(msg.sender == owner, "ERC721: only owner can approve");

        s_tokenApprovals[tokenId] = to;
        emit Approval(owner, to, tokenId);
    }

    /// @notice Who is approved to transfer this NFT (zero address = nobody)?
    function getApproved(uint256 tokenId) public view returns (address) {
        require(s_owners[tokenId] != address(0), "ERC721: token does not exist");
        return s_tokenApprovals[tokenId];
    }

    /// @notice Transfer an NFT from `from` to `to`.
    ///         The caller must be the owner, or approved for this token.
    function transferFrom(address from, address to, uint256 tokenId) public {
        require(ownerOf(tokenId) == from, "ERC721: from is not the owner");
        require(to != address(0), "ERC721: transfer to zero address");
        require(
            msg.sender == from || msg.sender == s_tokenApprovals[tokenId], "ERC721: caller is not owner or approved"
        );

        // Clear any approval, then move ownership.
        s_tokenApprovals[tokenId] = address(0);
        s_balances[from] -= 1;
        s_balances[to] += 1;
        s_owners[tokenId] = to;

        emit Transfer(from, to, tokenId);
    }
}
