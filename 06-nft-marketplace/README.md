# Assignment 06 — NFT Marketplace (Class Minting Marketplace)

## Spec
Build a "class minting marketplace":
- An **ERC-20 payment token**; one NFT costs **5 tokens** (18 decimals, so `5e18`).
- An **NFT collection** (ERC-721).
- A **Marketplace** contract: the user approves 5 ERC-20 tokens to the
  marketplace, then calls `buyNFT()`, which `transferFrom`s exactly 5 tokens
  to the marketplace and mints **one newly minted NFT** to the user.

## How it works
| Contract | File | Job |
|---|---|---|
| `ClassToken` | `src/ClassToken.sol` | Simple ERC-20 written from scratch (`transfer`, `approve`, `transferFrom`). |
| `ClassNFT` | `src/ClassNFT.sol` | Simple ERC-721. Only the marketplace (the "minter") can mint. |
| `Marketplace` | `src/Marketplace.sol` | `buyNFT()`: takes exactly `5e18` tokens via `transferFrom`, then mints one new NFT to the buyer. |

Buying flow:
1. Buyer calls `token.approve(marketplace, 5e18)`.
2. Buyer calls `marketplace.buyNFT()`.
3. Marketplace pulls 5 tokens in and mints the next token ID to the buyer.
   Without approval, `transferFrom` reverts, so no NFT is minted.

## Tests (`test/Marketplace.t.sol`)
- Approve 5 → buy → marketplace balance increases by 5, buyer balance
  decreases by 5, `ownerOf(newTokenId) == buyer`.
- Buying without approval reverts.
- A second buy mints the next token ID.

## Run it
```bash
forge build
forge test
```

Deploy locally: start `anvil` in another terminal, then:
```bash
forge script script/DeployMarketplace.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
(That key is Anvil's well-known first test account — local use only, never on a real network.)
