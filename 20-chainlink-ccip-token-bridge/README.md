# Assignment 20 — Chainlink CCIP Token Bridge

## Spec
Send test tokens between two chains using the Chainlink CCIP pattern:
a Sender on the source chain, a Receiver on the destination chain, and
the CCIP Router carrying the message. Locally the CCIP network is
simulated with a mock router and two token deployments.

## Tracing one transfer
1. **Source transaction** — Alice approves `CCIPSender` for 10 CTT and
   calls `sendTokens(destSelector, receiver, token, 10, bob)` with ETH
   for the CCIP fee. The sender pulls the tokens, approves the Router,
   builds an `EVM2AnyMessage` (receiver, data = bob's address,
   tokenAmounts), quotes the fee with `getFee()`, and calls
   `router.ccipSend()`. Tokens are locked in the Router on the source
   chain; Alice's source balance drops from 100 to 90.
2. **CCIP message ID** — `ccipSend()` returns a `messageId` (also in the
   `TokensSent` event). This ID identifies the transfer end to end.
3. **Destination balance** — the Router delivers an `Any2EVMMessage` to
   `CCIPReceiver.ccipReceive()` (only the Router may call it). The
   receiver decodes bob's address and mints 10 destination tokens to
   him. Bob's destination balance goes from 0 to 10.

## Local mock vs real testnet
- Here `test/mocks/MockRouter.sol` plays Chainlink's network and
  delivers instantly in the same transaction; chain selectors 111/222
  are pretend values, and the fee is a fixed 0.01 ETH.
- On real testnets (e.g. Ethereum Sepolia -> Avalanche Fuji) you would:
  get test ETH and test tokens from faucets, use Chainlink's real Router
  address and real chain selectors, approve the Router, call `ccipSend`,
  then track the `messageId` on the **CCIP Explorer**
  (ccip.chain.link) until the destination transaction lands, usually
  within some minutes. The Sender/Receiver code stays the same shape;
  only the Router address and selectors change.

## Contracts
- `src/Client.sol` — CCIP message structs (minimal local version).
- `src/IRouterClient.sol` — `getFee` / `ccipSend` / receiver interface.
- `src/CCIPSender.sol`, `src/CCIPReceiver.sol`, `src/CCIPToken.sol`.

## Run
```bash
forge build
forge test
```

## Deploy to local Anvil
Start `anvil` in a separate terminal, then:
```bash
forge script script/DeployCCIPBridge.s.sol \
  --rpc-url http://127.0.0.1:8545 --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
