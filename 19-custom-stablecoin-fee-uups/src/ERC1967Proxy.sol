// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ERC1967Proxy (simplified local version)
/// @notice A very small proxy. It stores the implementation address in the
///         ERC-1967 slot and forwards every call to that implementation
///         using delegatecall, so the implementation's code runs against
///         the PROXY's storage and balance. Users always talk to the
///         proxy address, even after upgrades.
contract ERC1967Proxy {
    bytes32 internal constant IMPLEMENTATION_SLOT = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    constructor(address implementation, bytes memory data) payable {
        bytes32 slot = IMPLEMENTATION_SLOT;
        assembly {
            sstore(slot, implementation)
        }
        // Run the initializer (e.g. initialize(owner)) through the proxy,
        // so state is written into the proxy's storage.
        if (data.length > 0) {
            (bool success, bytes memory returnData) = implementation.delegatecall(data);
            if (!success) {
                assembly {
                    revert(add(returnData, 32), mload(returnData))
                }
            }
        }
    }

    fallback() external payable {
        _delegate();
    }

    receive() external payable {
        _delegate();
    }

    function _delegate() internal {
        bytes32 slot = IMPLEMENTATION_SLOT;
        assembly {
            let impl := sload(slot)
            // Copy calldata to memory and delegatecall the implementation.
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), impl, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 { revert(0, returndatasize()) }
            default { return(0, returndatasize()) }
        }
    }
}
