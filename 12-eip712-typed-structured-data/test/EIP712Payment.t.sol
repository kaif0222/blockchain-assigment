// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EIP712Payment} from "../src/EIP712Payment.sol";

contract EIP712PaymentTest is Test {
    EIP712Payment paymentContract;

    uint256 signerPrivateKey = 0xB0B;
    address signer;
    address recipient = makeAddr("recipient");
    address relayer = makeAddr("relayer");

    function setUp() public {
        paymentContract = new EIP712Payment();
        signer = vm.addr(signerPrivateKey);
    }

    /// @notice Helper: sign a Payment the EIP-712 way.
    function signPayment(uint256 privateKey, EIP712Payment.Payment memory payment)
        internal
        view
        returns (bytes memory)
    {
        bytes32 paymentDigest = paymentContract.digest(payment);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, paymentDigest);
        return abi.encodePacked(r, s, v);
    }

    function testValidSignatureVerifies() public view {
        EIP712Payment.Payment memory payment = EIP712Payment.Payment({recipient: recipient, amount: 100 ether});
        bytes memory signature = signPayment(signerPrivateKey, payment);

        assertEq(paymentContract.recoverSigner(payment, signature), signer);
        assertTrue(paymentContract.verify(signer, payment, signature));
    }

    function testTamperedAmountFails() public view {
        EIP712Payment.Payment memory payment = EIP712Payment.Payment({recipient: recipient, amount: 100 ether});
        bytes memory signature = signPayment(signerPrivateKey, payment);

        // Attacker raises the amount but keeps the old signature.
        EIP712Payment.Payment memory tampered = EIP712Payment.Payment({recipient: recipient, amount: 1000 ether});
        assertFalse(paymentContract.verify(signer, tampered, signature));
    }

    function testTamperedRecipientFails() public {
        EIP712Payment.Payment memory payment = EIP712Payment.Payment({recipient: recipient, amount: 100 ether});
        bytes memory signature = signPayment(signerPrivateKey, payment);

        // Attacker redirects the payment to themselves.
        address attacker = makeAddr("attacker");
        EIP712Payment.Payment memory tampered = EIP712Payment.Payment({recipient: attacker, amount: 100 ether});
        assertFalse(paymentContract.verify(signer, tampered, signature));
    }

    function testWrongSignerFails() public {
        EIP712Payment.Payment memory payment = EIP712Payment.Payment({recipient: recipient, amount: 100 ether});
        bytes memory signature = signPayment(signerPrivateKey, payment);

        address someoneElse = makeAddr("someoneElse");
        assertFalse(paymentContract.verify(someoneElse, payment, signature));
    }

    function testExecutePaymentByRelayer() public {
        EIP712Payment.Payment memory payment = EIP712Payment.Payment({recipient: recipient, amount: 100 ether});
        bytes memory signature = signPayment(signerPrivateKey, payment);

        // A second wallet submits it; the signer pays no gas.
        vm.prank(relayer);
        paymentContract.executePayment(signer, payment, signature);

        assertEq(paymentContract.paidTo(recipient), 100 ether);
    }

    function testExecutePaymentCannotBeReplayed() public {
        EIP712Payment.Payment memory payment = EIP712Payment.Payment({recipient: recipient, amount: 100 ether});
        bytes memory signature = signPayment(signerPrivateKey, payment);

        paymentContract.executePayment(signer, payment, signature);

        vm.expectRevert("Signature already used");
        paymentContract.executePayment(signer, payment, signature);
    }

    function testDomainSeparatorBindsChainAndContract() public {
        bytes32 separatorHere = paymentContract.domainSeparator();

        // Same code, different contract address -> different domain,
        // so a signature for one contract is useless on the other.
        EIP712Payment otherContract = new EIP712Payment();
        assertTrue(separatorHere != otherContract.domainSeparator());
    }
}
