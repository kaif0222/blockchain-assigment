// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title EIP191SignedData
/// @notice Assignment 11: EIP-191 signed data.
///         A user signs a plain-text message with their wallet (off-chain,
///         no gas). This contract verifies the signature on-chain by
///         recovering WHO signed it. If even one word of the message is
///         changed, the recovered address will not match the signer.
contract EIP191SignedData {
    /// @notice Step 1: hash the plain-text message.
    function getMessageHash(string memory message) public pure returns (bytes32) {
        return keccak256(bytes(message));
    }

    /// @notice Step 2: add the EIP-191 prefix.
    ///         Wallets do NOT sign the raw hash. They sign:
    ///         "\x19Ethereum Signed Message:\n" + length + message
    ///         The prefix makes sure a signed message can never be
    ///         mistaken for a real transaction.
    function getEthSignedMessageHash(string memory message) public pure returns (bytes32) {
        bytes memory messageBytes = bytes(message);
        return
            keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n", _toString(messageBytes.length), messageBytes));
    }

    /// @notice Step 3: recover the signer's address from the signature.
    ///         A signature is 65 bytes: r (32) + s (32) + v (1).
    ///         ecrecover() does the actual cryptography.
    function recoverSigner(string memory message, bytes memory signature) public pure returns (address) {
        bytes32 ethSignedHash = getEthSignedMessageHash(message);
        (bytes32 r, bytes32 s, uint8 v) = _splitSignature(signature);
        return ecrecover(ethSignedHash, v, r, s);
    }

    /// @notice Step 4: the check we actually want.
    ///         True only if `expectedSigner` really signed this exact message.
    function verify(address expectedSigner, string memory message, bytes memory signature) public pure returns (bool) {
        return recoverSigner(message, signature) == expectedSigner;
    }

    /// @notice Split a 65-byte signature into r, s and v.
    function _splitSignature(bytes memory signature) internal pure returns (bytes32 r, bytes32 s, uint8 v) {
        require(signature.length == 65, "Invalid signature length");

        // Assembly reads the three pieces straight out of memory:
        // first 32 bytes = r, next 32 bytes = s, last byte = v.
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
    }

    /// @notice Convert a number to its text form (needed for the prefix,
    ///         which contains the message length as text, e.g. "...:\n11").
    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}
