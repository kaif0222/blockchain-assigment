# 04 — ERC-20 Token

## Spec

Create a fungible ERC-20 token from scratch. Transfer tokens between two
wallets. Then use `approve` + `transferFrom` so a spender can move a
limited amount on the owner's behalf.

## How it works

`src/MyToken.sol` implements the core ERC-20 standard by hand (no
OpenZeppelin import):

- `name`, `symbol`, `decimals` (18), `totalSupply` — token metadata. The
  constructor creates the initial supply and gives it all to the deployer.
- `balanceOf[address]` — how many tokens each wallet owns.
- `transfer(to, value)` — move your own tokens to another wallet. Reverts
  if your balance is too low. Emits `Transfer`.
- `approve(spender, value)` — give `spender` permission to move up to
  `value` of your tokens. Emits `Approval`.
- `transferFrom(from, to, value)` — the spender moves tokens from `from`.
  It checks the allowance first, decreases it by the amount spent, and
  reverts if the spender tries to exceed it.

"Fungible" means every token is identical and interchangeable, like cash —
the opposite of an NFT (assignment 05), where each token is unique.

The tests walk through the exact spec flow: deployer → Alice → Bob
transfers, then Alice approves Bob for 40, Bob spends 25 (allowance drops
to 15), and spending 41 reverts.

## Run it

```bash
forge build
forge test
```

Deploy to a local chain (start `anvil` in a separate terminal first):

```bash
forge script script/DeployMyToken.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The key above is Anvil's well-known first test account — local use only,
never use it on a real network.)
