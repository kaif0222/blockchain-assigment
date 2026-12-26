// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EIP191SignedData} from "../src/EIP191SignedData.sol";

contract EIP191SignedDataTest is Test {
    EIP191SignedData verifier;

    uint256 signerPrivateKey = 0xA11CE;
    address signer;

    function setUp() public {
        verifier = new EIP191SignedData();
        signer = vm.addr(signerPrivateKey);
    }

    /// @notice Helper: sign a message the way a wallet would (EIP-191).
    function signMessage(uint256 privateKey, string memory message) internal view returns (bytes memory) {
        bytes32 ethSignedHash = verifier.getEthSignedMessageHash(message);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, ethSignedHash);
        return abi.encodePacked(r, s, v);
    }

    function testRecoverSignerMatchesSigner() public view {
        string memory message = "I approve this payment";
        bytes memory signature = signMessage(signerPrivateKey, message);

        address recovered = verifier.recoverSigner(message, signature);
        assertEq(recovered, signer);
        assertTrue(verifier.verify(signer, message, signature));
    }

    /// @notice The key spec point: change ONE WORD and the signature
    ///         no longer matches the expected signer.
    function testChangedWordBreaksSignature() public view {
        string memory message = "I approve this payment";
        bytes memory signature = signMessage(signerPrivateKey, message);

        // One word changed: "approve" -> "reject"
        string memory tampered = "I reject this payment";

        address recovered = verifier.recoverSigner(tampered, signature);
        assertTrue(recovered != signer);
        assertFalse(verifier.verify(signer, tampered, signature));
    }

    function testWrongSignerFails() public {
        string memory message = "Hello blockchain";
        bytes memory signature = signMessage(signerPrivateKey, message);

        address someoneElse = makeAddr("someoneElse");
        assertFalse(verifier.verify(someoneElse, message, signature));
    }

    function testMessageHashIsDeterministic() public view {
        assertEq(verifier.getMessageHash("hello"), verifier.getMessageHash("hello"));
        assertTrue(verifier.getMessageHash("hello") != verifier.getMessageHash("helloo"));
    }

    function testInvalidSignatureLengthReverts() public {
        vm.expectRevert("Invalid signature length");
        verifier.recoverSigner("hello", hex"1234");
    }
}
