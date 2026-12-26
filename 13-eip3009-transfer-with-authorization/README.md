# Assignment 13 — EIP-3009 Transfer With Authorization

Gasless token transfers: the holder signs, someone else submits.

## Spec

- Token holder signs a transfer: recipient, amount, validity window
  (`validAfter` / `validBefore`), and a unique nonce.
- A **second wallet** (relayer) submits it on-chain and pays the gas.
- The authorization works **only once**; replay must revert.
- Expired or not-yet-valid authorizations must revert.

## How it works

`TransferAuthorizationToken` is a simple ERC20 plus EIP-3009:

1. The holder signs an EIP-712 typed message
   `TransferWithAuthorization(from, to, value, validAfter, validBefore, nonce)`
   under this token's domain (name, version, chainId, contract address).
   Signing is off-chain and free.
2. Anyone — the relayer — calls `transferWithAuthorization(...)` with
   those fields plus the signature, and pays the gas.
3. The contract checks, in order:
   - `validAfter < block.timestamp < validBefore` (validity window),
   - `authorizationState[from][nonce]` is still false (never used),
   - the signature recovers to `from` (the holder really signed it).
4. It marks the nonce used **before** moving tokens, then transfers.

The random `nonce` is what makes each authorization unique: even two
identical payments get different nonces, and `authorizationState`
guarantees each one can be executed exactly once. This is the mechanism
behind USDC's gasless transfers.

Note: full EIP-3009 also defines `receiveWithAuthorization` and
`v/r/s` signature overloads; this assignment implements the core
`transferWithAuthorization` with a single `bytes` signature.

## Run

```bash
forge build
forge test
```

## Deploy to local Anvil

Start `anvil` in a separate terminal, then:

```bash
forge script script/DeployTransferAuthorizationToken.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The private key above is Anvil's well-known first test account — local
use only, never use it with real funds.)
