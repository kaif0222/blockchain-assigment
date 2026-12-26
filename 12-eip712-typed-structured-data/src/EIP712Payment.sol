// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title EIP712Payment
/// @notice Assignment 12: EIP-712 typed structured data.
///         Instead of signing a plain text blob, the user signs a
///         structured Payment (recipient + amount). The wallet shows
///         these fields clearly, and the signature is tied to THIS
///         contract on THIS chain through the "domain", so it cannot
///         be replayed anywhere else.
contract EIP712Payment {
    /// @notice The structured message being signed.
    struct Payment {
        address recipient;
        uint256 amount;
    }

    // Type hash: fingerprint of the struct's shape.
    // Must match the struct definition exactly, field names included.
    bytes32 public constant PAYMENT_TYPEHASH = keccak256("Payment(address recipient,uint256 amount)");

    // Domain type hash: standard EIP-712 domain shape.
    bytes32 public constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    string public name = "EIP712Payment";
    string public version = "1";

    // Simple ledger so executePayment() has something to do:
    // how much each recipient has been paid through signed payments.
    mapping(address => uint256) public paidTo;
    // Each signature can be used only once.
    mapping(bytes32 => bool) public usedDigests;

    event PaymentExecuted(address indexed signer, address indexed recipient, uint256 amount);

    /// @notice The domain separator identifies WHERE this signature is
    ///         valid: this app name, this version, this chain, this
    ///         contract address. Change any of them and every old
    ///         signature becomes invalid.
    function domainSeparator() public view returns (bytes32) {
        return keccak256(
            abi.encode(DOMAIN_TYPEHASH, keccak256(bytes(name)), keccak256(bytes(version)), block.chainid, address(this))
        );
    }

    /// @notice Hash the Payment struct (its contents + its shape).
    function hashPayment(Payment memory payment) public pure returns (bytes32) {
        return keccak256(abi.encode(PAYMENT_TYPEHASH, payment.recipient, payment.amount));
    }

    /// @notice The final digest the wallet actually signs:
    ///         keccak256("\x19\x01" + domainSeparator + structHash)
    ///         "\x19\x01" is the EIP-712 version byte prefix.
    function digest(Payment memory payment) public view returns (bytes32) {
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator(), hashPayment(payment)));
    }

    /// @notice Recover who signed this Payment.
    function recoverSigner(Payment memory payment, bytes memory signature) public view returns (address) {
        (bytes32 r, bytes32 s, uint8 v) = _splitSignature(signature);
        return ecrecover(digest(payment), v, r, s);
    }

    /// @notice True only if `signer` signed exactly this Payment.
    ///         Tamper with amount or recipient and it returns false.
    function verify(address signer, Payment memory payment, bytes memory signature) public view returns (bool) {
        return recoverSigner(payment, signature) == signer;
    }

    /// @notice Optional use case: anyone (a relayer) can submit the
    ///         signed Payment; the contract records the payment.
    ///         The signer pays no gas. Each signature works once.
    function executePayment(address signer, Payment memory payment, bytes memory signature) public {
        require(verify(signer, payment, signature), "Invalid signature");

        bytes32 paymentDigest = digest(payment);
        require(!usedDigests[paymentDigest], "Signature already used");
        usedDigests[paymentDigest] = true;

        paidTo[payment.recipient] += payment.amount;
        emit PaymentExecuted(signer, payment.recipient, payment.amount);
    }

    /// @notice Split a 65-byte signature into r, s and v.
    function _splitSignature(bytes memory signature) internal pure returns (bytes32 r, bytes32 s, uint8 v) {
        require(signature.length == 65, "Invalid signature length");
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
    }
}
