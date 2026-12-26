# Blockchain Fundamentals

## Assignment

Trace a Bitcoin payment from wallet to confirmed block, step by step.
Then explain how Ethereum extends this model.

---

## Part 1: A Bitcoin Payment, Step by Step

### Step 1: Keys and Addresses

A Bitcoin wallet does not hold coins. It holds **keys**. When you create a
wallet, it generates a **private key** — a secret random number that only you
know. From the private key, mathematics derives a **public key**, and from
the public key the wallet derives an **address**, which is like an account
number you can safely share with anyone.

The important point: the private key proves ownership. Anyone who has the
private key can spend the bitcoin at that address, and nobody without it can.
There is no bank to call if you lose it.

### Step 2: What You Actually Own — UTXOs

Bitcoin does not track account balances the way a bank does. Instead, it
tracks **UTXOs** (Unspent Transaction Outputs). Think of UTXOs as banknotes
in your pocket: you might hold one note of 0.5 BTC and another of 0.3 BTC,
giving you 0.8 BTC in total. When you pay someone, you hand over whole
notes as **inputs** and receive **change** back as a new output, just like
paying with cash.

### Step 3: Creating and Signing the Transaction

Suppose you want to send 0.6 BTC to a friend. Your wallet:

1. Selects UTXOs you own that add up to at least 0.6 BTC plus a small fee
   (for example, the 0.5 and 0.3 notes).
2. Builds a transaction with **inputs** (the UTXOs being spent) and
   **outputs** (0.6 BTC to your friend's address, and the change, about
   0.199 BTC, back to your own address). The small difference left over is
   the **transaction fee**.
3. **Signs** the transaction with your private key. The signature proves you
   authorized spending those inputs, without revealing the private key
   itself. Anyone can verify the signature using your public key.

### Step 4: Broadcast to the Network

Your wallet sends the signed transaction to the Bitcoin network, a
peer-to-peer network of thousands of computers called **nodes**. Each node
that receives it checks it and passes it on to other nodes, so within
seconds the transaction spreads across the whole network.

### Step 5: What Nodes Check

Before accepting a transaction, every node independently verifies it:

- **Signatures are valid** — the transaction was really signed by the owner
  of the inputs.
- **Inputs exist and are unspent** — the UTXOs being spent are real and have
  not already been spent. This is how **double spending** (spending the
  same coin twice) is prevented.
- **Amounts balance** — the outputs are not worth more than the inputs. The
  difference is the fee; new money cannot be created out of nothing.
- **Format rules** — the transaction follows the protocol rules (correct
  size, valid addresses, and so on).

If any check fails, nodes reject and drop the transaction. If it passes,
the transaction waits in each node's **mempool** — a waiting room of
unconfirmed transactions.

### Step 6: What Miners Do

**Miners** are special nodes that compete to add the next **block** of
transactions to the blockchain. A miner:

1. **Selects transactions** from the mempool, usually preferring the ones
   paying the highest fees, because the miner earns those fees.
2. **Builds a candidate block** containing those transactions, plus a
   special first transaction called the **coinbase transaction**, which pays
   the miner the block reward (newly created bitcoin) plus all the fees
   from the block's transactions.
3. Includes the **hash of the previous block** in the new block's header.
   This is what links blocks into a chain: changing any old block would
   change its hash and break every block after it.
4. Performs **proof-of-work**: the miner repeatedly changes a throwaway
   number in the header called the **nonce** and hashes the header again
   and again, searching for a hash that is below a target value set by the
   network (in practice, a hash starting with many zeros). There is no
   shortcut — the only way is to try billions of nonces. This brute-force
   search is what makes rewriting history so expensive: an attacker would
   have to redo all that work faster than the rest of the network combined.

### Step 7: Block Propagation and Confirmation

When a miner finds a valid nonce, it broadcasts the finished block. Every
node checks the block: the proof-of-work is valid, every transaction inside
is valid, and the coinbase does not pay more than allowed. If it checks
out, nodes add it to their copy of the blockchain and remove its
transactions from their mempools.

Your payment is now **confirmed** — it is inside a block. Each additional
block built on top of it adds another **confirmation**. One confirmation
means one block on top; six confirmations is the traditional standard for
large payments. With every confirmation, reversing your payment becomes
exponentially harder, because an attacker would need to re-mine your block
and every block after it. This is called **probabilistic finality**: a
transaction is never final with absolute mathematical certainty, but after
enough confirmations it is final for all practical purposes.

---

## Part 2: How Ethereum Extends This Model

Ethereum keeps Bitcoin's core ideas — a peer-to-peer network, blocks linked
by hashes, digital signatures, and (originally) proof-of-work, now
proof-of-stake — but generalizes what a transaction can do. Bitcoin
transactions mostly just move coins. Ethereum transactions can run
**programs**.

### Accounts Instead of UTXOs

Ethereum uses an **account model**, closer to a bank. Every address is an
account with a balance, and a transaction simply moves value from one
account to another. There are two kinds of accounts:

- **Externally owned accounts (EOAs)** — controlled by a private key, like a
  normal wallet.
- **Contract accounts** — controlled by code. A smart contract lives at an
  address, holds its own balance, and has its own storage.

Each account also has a **nonce**, a counter of how many transactions it has
sent, which prevents the same transaction from being replayed.

### The EVM and Smart Contracts

The **Ethereum Virtual Machine (EVM)** is a computer that every node runs.
A **smart contract** is a program deployed to the blockchain; when a
transaction calls it, every node executes the same code and must reach the
same result. Because the code and its data live on-chain and execute
exactly as written, contracts can hold money and enforce rules — "release
these funds only when these conditions are met" — without a trusted
middleman.

### Gas

Running code costs resources, so every operation in the EVM has a price
measured in **gas**. The sender of a transaction pays
`gas used × gas price` in ETH. Gas serves two purposes: it pays validators
for their work, and it stops infinite loops — a program that runs forever
simply runs out of gas and stops. Reading data with a `view` call is free
because it does not change state and is not recorded on-chain; only
transactions that change state cost gas.

### State

All accounts, balances, contract code, and contract storage together make
up Ethereum's **world state**. Each block contains a hash (the state root)
that summarizes the entire state after its transactions run. So while
Bitcoin's chain records a history of coin movements, Ethereum's chain
records a history of **state changes**: every block moves the world from
one agreed state to the next, and anyone can verify the transition by
re-running the transactions.

### Summary

Bitcoin proved that a network with no central authority can agree on who
owns what, using signatures, UTXOs, and proof-of-work. Ethereum extended
that agreement from simple payments to arbitrary computation: accounts
replace UTXOs, the EVM runs smart contracts, gas prices the computation,
and the chain tracks a global state that any program can read and update
under rules enforced by code instead of trust.
