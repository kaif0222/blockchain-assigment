// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {UUPSUpgradeable} from "./UUPSUpgradeable.sol";
import {StableCoin} from "./StableCoin.sol";
import {AggregatorV3Interface} from "./AggregatorV3Interface.sol";

/// @title StableCoinEngineV1
/// @notice Collateral-backed stablecoin engine (same model as assignment
///         18) that lives BEHIND a UUPS proxy so it can be upgraded.
///         V1 minting is FEE-FREE. V2 overrides _mintFee() to charge a
///         flat $1 fee per mint, sent to the treasury.
///
///         The StableCoin token is separate and its owner is the proxy
///         address, so mint/burn permission survives the engine upgrade:
///         the proxy address never changes, only the code behind it.
contract StableCoinEngineV1 is UUPSUpgradeable {
    uint256 public constant LIQUIDATION_THRESHOLD = 50; // 200% collateralization
    uint256 public constant MIN_HEALTH_FACTOR = 1e18;
    uint256 private constant PRECISION = 1e18;
    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10; // feed: 8 decimals

    // ---- storage layout: V2 must keep this exact order ----
    bool private _initialized;
    address public owner;
    StableCoin public stableCoin;
    AggregatorV3Interface public priceFeed;
    address public treasury;
    mapping(address => uint256) public collateralDeposited; // ETH wei
    mapping(address => uint256) public stableCoinMinted; // debt in DSC (=$)

    event CollateralDeposited(address indexed user, uint256 amount);
    event CollateralRedeemed(address indexed user, uint256 amount);
    event StableCoinMinted(address indexed user, uint256 amount, uint256 fee);
    event StableCoinBurned(address indexed user, uint256 amount);

    error AlreadyInitialized();
    error NotOwner();
    error ZeroAmount();
    error AmountTooSmallForFee();
    error InsufficientCollateral();
    error BreaksHealthFactor(uint256 healthFactor);
    error TransferFailed();

    constructor() {
        _initialized = true; // lock the implementation itself
    }

    /// @notice Runs once through the proxy at deploy time.
    function initialize(address _stableCoin, address _priceFeed, address _treasury, address _owner) public {
        if (_initialized) revert AlreadyInitialized();
        _initialized = true;
        stableCoin = StableCoin(_stableCoin);
        priceFeed = AggregatorV3Interface(_priceFeed);
        treasury = _treasury;
        owner = _owner;
    }

    function version() public pure virtual returns (uint256) {
        return 1;
    }

    /// @notice The minting fee. V1 charges nothing; V2 overrides this.
    function _mintFee() internal pure virtual returns (uint256) {
        return 0;
    }

    // ---------------- user actions ----------------

    function depositCollateral() public payable {
        if (msg.value == 0) revert ZeroAmount();
        collateralDeposited[msg.sender] += msg.value;
        emit CollateralDeposited(msg.sender, msg.value);
    }

    /// @notice Mint `amount` DSC of debt. The flat fee (0 in V1, $1 in V2)
    ///         is taken out of the minted amount and sent to the treasury:
    ///         debt increases by the full `amount`, the user receives
    ///         `amount - fee`, the treasury receives `fee`.
    function mintStableCoin(uint256 amount) public {
        if (amount == 0) revert ZeroAmount();
        uint256 fee = _mintFee();
        if (amount <= fee) revert AmountTooSmallForFee();

        stableCoinMinted[msg.sender] += amount;
        _revertIfHealthFactorBroken(msg.sender);

        stableCoin.mint(msg.sender, amount - fee);
        if (fee > 0) {
            stableCoin.mint(treasury, fee);
        }
        emit StableCoinMinted(msg.sender, amount, fee);
    }

    function burnStableCoin(uint256 amount) public {
        stableCoinMinted[msg.sender] -= amount;
        bool success = stableCoin.transferFrom(msg.sender, address(this), amount);
        if (!success) revert TransferFailed();
        stableCoin.burn(amount);
        emit StableCoinBurned(msg.sender, amount);
    }

    function redeemCollateral(uint256 amount) public {
        if (collateralDeposited[msg.sender] < amount) revert InsufficientCollateral();
        collateralDeposited[msg.sender] -= amount;
        _revertIfHealthFactorBroken(msg.sender);
        emit CollateralRedeemed(msg.sender, amount);
        (bool success,) = payable(msg.sender).call{value: amount}("");
        if (!success) revert TransferFailed();
    }

    // ---------------- views / math ----------------

    function getUsdValue(uint256 ethAmount) public view returns (uint256) {
        (, int256 price,,,) = priceFeed.latestRoundData();
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * ethAmount) / PRECISION;
    }

    function getHealthFactor(address user) public view returns (uint256) {
        uint256 debt = stableCoinMinted[user];
        if (debt == 0) return type(uint256).max;
        uint256 collateralValueUsd = getUsdValue(collateralDeposited[user]);
        uint256 collateralAdjusted = (collateralValueUsd * LIQUIDATION_THRESHOLD) / 100;
        return (collateralAdjusted * PRECISION) / debt;
    }

    function _revertIfHealthFactorBroken(address user) internal view {
        uint256 healthFactor = getHealthFactor(user);
        if (healthFactor < MIN_HEALTH_FACTOR) revert BreaksHealthFactor(healthFactor);
    }

    /// @notice Only the owner may upgrade the engine.
    function _authorizeUpgrade(address) internal override {
        if (msg.sender != owner) revert NotOwner();
    }
}
