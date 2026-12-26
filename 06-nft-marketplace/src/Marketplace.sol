// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ClassToken} from "./ClassToken.sol";
import {ClassNFT} from "./ClassNFT.sol";

/// @title Marketplace (class minting marketplace)
/// @notice How buying works, step by step:
///         1. The user approves 5 ClassTokens to this marketplace
///            (token.approve(marketplace, 5e18)).
///         2. The user calls buyNFT().
///         3. The marketplace takes exactly 5 tokens with transferFrom().
///         4. The marketplace mints ONE newly minted NFT to the user.
contract Marketplace {
    ClassToken public paymentToken;
    ClassNFT public nft;

    /// @notice Price of one NFT: 5 tokens. 18 decimals, so 5e18.
    uint256 public constant NFT_PRICE = 5e18;

    event NFTBought(address indexed buyer, uint256 indexed tokenId, uint256 pricePaid);

    constructor(address _paymentToken, address _nft) {
        paymentToken = ClassToken(_paymentToken);
        nft = ClassNFT(_nft);
    }

    /// @notice Buy one NFT for exactly 5 payment tokens.
    /// @dev The buyer must approve this contract for 5e18 first,
    ///      otherwise transferFrom reverts and no NFT is minted.
    function buyNFT() external returns (uint256 tokenId) {
        // Step 1: take exactly 5 tokens from the buyer.
        bool paid = paymentToken.transferFrom(msg.sender, address(this), NFT_PRICE);
        require(paid, "Payment failed");

        // Step 2: mint one new NFT to the buyer.
        tokenId = nft.mint(msg.sender);

        emit NFTBought(msg.sender, tokenId, NFT_PRICE);
    }
}
