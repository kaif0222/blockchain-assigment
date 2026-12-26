// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {SimpleERC20} from "./SimpleERC20.sol";
import {SimpleERC721} from "./SimpleERC721.sol";

/// @title Marketplace
/// @notice The same minting marketplace as assignment 06, wired to one
///         project's own token and NFT: approve 5 tokens, call buyNFT(),
///         the marketplace takes exactly 5 tokens and mints one new NFT.
contract Marketplace {
    SimpleERC20 public paymentToken;
    SimpleERC721 public nft;

    /// @notice Price of one NFT: 5 tokens (18 decimals, so 5e18).
    uint256 public constant NFT_PRICE = 5e18;

    event NFTBought(address indexed buyer, uint256 indexed tokenId, uint256 pricePaid);

    constructor(address _paymentToken, address _nft) {
        paymentToken = SimpleERC20(_paymentToken);
        nft = SimpleERC721(_nft);
    }

    function buyNFT() external returns (uint256 tokenId) {
        bool paid = paymentToken.transferFrom(msg.sender, address(this), NFT_PRICE);
        require(paid, "Payment failed");
        tokenId = nft.mint(msg.sender);
        emit NFTBought(msg.sender, tokenId, NFT_PRICE);
    }
}
