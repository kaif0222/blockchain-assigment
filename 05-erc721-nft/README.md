# 05 — ERC-721 NFT

## Spec

Create a minimal ERC-721 NFT contract. Mint two NFTs with distinct token
IDs, transfer one to another wallet, and verify ownership of each with
`ownerOf`.

## How it works

`src/MyNFT.sol` implements the core ERC-721 standard by hand (no
OpenZeppelin import). Unlike an ERC-20 token, where every unit is
identical, each NFT is unique: it has its own token ID, its own owner, and
its own metadata URI.

- `mint(to, uri)` — creates a new NFT for `to` with the next token ID
  (0, 1, 2, ...) and an optional metadata URI (usually an IPFS link to the
  image/description). Returns the new token ID. Emits `Transfer` from the
  zero address.
- `ownerOf(tokenId)` — who owns this NFT. Reverts if it does not exist.
- `balanceOf(owner)` — how many NFTs an address owns.
- `tokenURI(tokenId)` — the metadata URI stored at mint time.
- `approve(to, tokenId)` — the owner lets `to` transfer this one NFT.
  Emits `Approval`.
- `transferFrom(from, to, tokenId)` — moves the NFT. The caller must be
  the owner or the approved address; the approval is cleared afterwards.

The main test follows the spec exactly: mint two NFTs to Alice (IDs 0 and
1), transfer ID 0 to Bob, then assert `ownerOf(0) == Bob` and
`ownerOf(1) == Alice`.

## Run it

```bash
forge build
forge test
```

Deploy to a local chain (start `anvil` in a separate terminal first):

```bash
forge script script/DeployMyNFT.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The key above is Anvil's well-known first test account — local use only,
never use it on a real network.)
