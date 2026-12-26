# Assignment 11 — EIP-191 Signed Data

Sign a plain-text message with a wallet, then verify it inside a smart
contract by recovering who signed it.

## Spec

- Sign a plain-text message off-chain (no gas).
- Verify on-chain: recover the signer's address from the signature.
- Changing even one word of the message must break the signature.

## How it works

Wallets never sign the raw message. Under EIP-191 they sign:

```
"\x19Ethereum Signed Message:\n" + <message length as text> + <message>
```

The prefix guarantees a signed message can never be confused with a real
transaction. `EIP191SignedData` mirrors this:

1. `getMessageHash(message)` — keccak256 of the text.
2. `getEthSignedMessageHash(message)` — hash of the prefixed message,
   exactly what the wallet signed.
3. `recoverSigner(message, signature)` — splits the 65-byte signature
   into `r`, `s`, `v` and uses `ecrecover` to get the signer's address.
4. `verify(expectedSigner, message, signature)` — true only if the
   recovered address equals the expected signer.

Because the hash covers every character, changing one word produces a
completely different hash, so `ecrecover` returns a different (random)
address and verification fails. The test
`testChangedWordBreaksSignature` proves exactly this.

## Run

```bash
forge build
forge test
```

## Deploy to local Anvil

Start `anvil` in a separate terminal, then:

```bash
forge script script/DeployEIP191SignedData.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The private key above is Anvil's well-known first test account — local
use only, never use it with real funds.)
