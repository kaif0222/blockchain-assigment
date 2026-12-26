// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {StableCoinEngineV1} from "./StableCoinEngineV1.sol";

/// @title StableCoinEngineV2
/// @notice Upgrade of the engine that introduces a FLAT $1 minting fee.
///         Every successful mint sends 1 DSC ($1 worth) to the treasury;
///         the borrower receives the rest and owes the full amount.
///         Inheriting V1 keeps the storage layout identical, so all
///         collateral and debt positions carry over unchanged.
contract StableCoinEngineV2 is StableCoinEngineV1 {
    uint256 public constant MINT_FEE = 1e18; // flat $1, DSC has 18 decimals

    function _mintFee() internal pure override returns (uint256) {
        return MINT_FEE;
    }

    function version() public pure override returns (uint256) {
        return 2;
    }
}
