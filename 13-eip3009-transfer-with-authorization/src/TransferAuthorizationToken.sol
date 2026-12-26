// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title TransferAuthorizationToken
/// @notice Assignment 13: EIP-3009 transfer with authorization.
///         The token holder SIGNS a transfer off-chain (recipient,
///         amount, validity window, unique nonce) and pays NO gas.
///         A second wallet (the relayer) submits it on-chain and pays
///         the gas. Each authorization works exactly once.
///         This is how USDC gasless transfers work.
contract TransferAuthorizationToken {
    // ---------- Simple ERC20 part ----------
    string public name = "Authorization Token";
    string public symbol = "AUTH";
    uint8 public decimals = 18;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    // ---------- EIP-3009 part ----------
    // Type hash of the authorization message. Field order and names
    // must match EIP-3009 exactly.
    bytes32 public constant TRANSFER_WITH_AUTHORIZATION_TYPEHASH = keccak256(
        "TransferWithAuthorization(address from,address to,uint256 value,uint256 validAfter,uint256 validBefore,bytes32 nonce)"
    );

    bytes32 public constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");

    string public version = "1";

    /// @notice authorizationState[from][nonce] = true once that
    ///         authorization has been used. This is what makes every
    ///         authorization work only once (no replay).
    mapping(address => mapping(bytes32 => bool)) public authorizationState;

    event AuthorizationUsed(address indexed authorizer, bytes32 indexed nonce);

    constructor(uint256 initialSupply) {
        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;
        emit Transfer(address(0), msg.sender, initialSupply);
    }

    // ---------- ERC20 functions ----------
    function transfer(address to, uint256 value) public returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value) public returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) public returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        require(allowed >= value, "Allowance exceeded");
        if (allowed != type(uint256).max) {
            allowance[from][msg.sender] = allowed - value;
        }
        _transfer(from, to, value);
        return true;
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(to != address(0), "Invalid recipient");
        require(balanceOf[from] >= value, "Insufficient balance");
        balanceOf[from] -= value;
        balanceOf[to] += value;
        emit Transfer(from, to, value);
    }

    // ---------- EIP-712 domain ----------
    function domainSeparator() public view returns (bytes32) {
        return keccak256(
            abi.encode(DOMAIN_TYPEHASH, keccak256(bytes(name)), keccak256(bytes(version)), block.chainid, address(this))
        );
    }

    // ---------- EIP-3009: transfer with authorization ----------
    /// @notice Execute a transfer that `from` authorized by signature.
    ///         ANYONE can call this (the relayer) and pays the gas;
    ///         the tokens move from `from` to `to` only if:
    ///         - the current time is inside (validAfter, validBefore)
    ///         - this nonce was never used by `from` before
    ///         - the signature really comes from `from`
    function transferWithAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        bytes memory signature
    ) public {
        // 1. Validity window: not too early, not expired.
        require(block.timestamp > validAfter, "Authorization not yet valid");
        require(block.timestamp < validBefore, "Authorization expired");

        // 2. Once only: this nonce must be unused.
        require(!authorizationState[from][nonce], "Authorization already used");

        // 3. The signature must recover to `from`.
        bytes32 digest = _authorizationDigest(from, to, value, validAfter, validBefore, nonce);
        address signer = _recover(digest, signature);
        require(signer == from, "Invalid signature");

        // Mark used BEFORE moving tokens, so it can never run twice.
        authorizationState[from][nonce] = true;
        emit AuthorizationUsed(from, nonce);

        _transfer(from, to, value);
    }

    /// @notice The EIP-712 digest of an authorization: what the holder signs.
    function _authorizationDigest(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce
    ) internal view returns (bytes32) {
        bytes32 structHash = keccak256(
            abi.encode(TRANSFER_WITH_AUTHORIZATION_TYPEHASH, from, to, value, validAfter, validBefore, nonce)
        );
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator(), structHash));
    }

    /// @notice Public helper so wallets/tests can get the digest to sign.
    function authorizationDigest(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce
    ) public view returns (bytes32) {
        return _authorizationDigest(from, to, value, validAfter, validBefore, nonce);
    }

    function _recover(bytes32 digest, bytes memory signature) internal pure returns (address) {
        require(signature.length == 65, "Invalid signature length");
        bytes32 r;
        bytes32 s;
        uint8 v;
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
        return ecrecover(digest, v, r, s);
    }
}
