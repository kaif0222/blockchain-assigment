# Assignment 12 — EIP-712 Typed Structured Data

Sign structured data (a `Payment` with recipient + amount) instead of a
plain-text blob, and verify it on-chain.

## Spec

- Define a `Payment` message: `recipient`, `amount`.
- Sign it with a domain identifying the chain and the verifying contract
  (name, version, chainId, verifyingContract).
- Verify on-chain. Tampered amount/recipient or wrong signer must fail.

## How it works

EIP-191 (previous assignment) signs unreadable text. EIP-712 signs
**typed fields**, so the wallet can show the user exactly what they are
approving: "Pay 100 to 0xabc...".

Three hashes combine into the final digest:

1. **Domain separator** — identifies where the signature is valid:
   app name, version, `block.chainid`, and this contract's address.
   A signature made for one contract/chain is invalid everywhere else.
2. **Struct hash** — `keccak256(abi.encode(PAYMENT_TYPEHASH, recipient, amount))`,
   where `PAYMENT_TYPEHASH` fingerprints the struct's shape:
   `"Payment(address recipient,uint256 amount)"`.
3. **Digest** — `keccak256("\x19\x01" || domainSeparator || structHash)`.
   This is what the wallet signs; `ecrecover` on it returns the signer.

`verify(signer, payment, signature)` compares the recovered address with
the expected signer. Changing the amount or recipient changes the struct
hash, so recovery returns a different address and verification fails.

Bonus: `executePayment()` lets a relayer submit the signed payment (the
signer pays no gas) and records it in `paidTo`, with each signature
usable only once.

## Run

```bash
forge build
forge test
```

## Deploy to local Anvil

Start `anvil` in a separate terminal, then:

```bash
forge script script/DeployEIP712Payment.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The private key above is Anvil's well-known first test account — local
use only, never use it with real funds.)
