// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title UUPSUpgradeable (simplified local version)
/// @notice UUPS = Universal Upgradeable Proxy Standard (ERC-1822).
///         The upgrade logic lives in the IMPLEMENTATION contract itself,
///         not in the proxy. The proxy only forwards calls (delegatecall)
///         and stores the implementation address in the ERC-1967 slot.
///         This is a minimal teaching version of OpenZeppelin's contract.
abstract contract UUPSUpgradeable {
    // ERC-1967 slot where the proxy stores the implementation address:
    // keccak256("eip1967.proxy.implementation") - 1
    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    // Address of this implementation contract itself (set at deploy time).
    // Used to check that upgradeToAndCall is called THROUGH the proxy.
    address private immutable __self;

    event Upgraded(address indexed implementation);

    error UUPSUnauthorizedCallContext();
    error ERC1967InvalidImplementation(address implementation);

    constructor() {
        __self = address(this);
    }

    /// @notice Only allow the call when it comes through the proxy,
    ///         i.e. we are delegatecalled and the proxy points at us.
    modifier onlyProxy() {
        if (address(this) == __self || _getImplementation() != __self) {
            revert UUPSUnauthorizedCallContext();
        }
        _;
    }

    /// @notice ERC-1822: proves this contract is UUPS-compatible.
    ///         Must be called directly on the implementation, not via proxy.
    function proxiableUUID() external view virtual returns (bytes32) {
        if (address(this) != __self) revert UUPSUnauthorizedCallContext();
        return IMPLEMENTATION_SLOT;
    }

    /// @notice Point the proxy at a new implementation, optionally calling
    ///         a setup function on it in the same transaction.
    function upgradeToAndCall(address newImplementation, bytes memory data) external payable virtual onlyProxy {
        _authorizeUpgrade(newImplementation);

        // Safety check: the new implementation must itself be UUPS,
        // otherwise the proxy could never be upgraded again.
        try UUPSUpgradeable(newImplementation).proxiableUUID() returns (bytes32 slot) {
            if (slot != IMPLEMENTATION_SLOT) {
                revert ERC1967InvalidImplementation(newImplementation);
            }
        } catch {
            revert ERC1967InvalidImplementation(newImplementation);
        }

        _setImplementation(newImplementation);
        emit Upgraded(newImplementation);

        if (data.length > 0) {
            (bool success, bytes memory returnData) = newImplementation.delegatecall(data);
            if (!success) {
                assembly {
                    revert(add(returnData, 32), mload(returnData))
                }
            }
        }
    }

    /// @notice Each implementation decides WHO may upgrade (e.g. only owner).
    function _authorizeUpgrade(address newImplementation) internal virtual;

    function _getImplementation() internal view returns (address impl) {
        bytes32 slot = IMPLEMENTATION_SLOT;
        assembly {
            impl := sload(slot)
        }
    }

    function _setImplementation(address impl) internal {
        bytes32 slot = IMPLEMENTATION_SLOT;
        assembly {
            sstore(slot, impl)
        }
    }
}
