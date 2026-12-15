# ABI Encoder Demo (Foundry)

A Solidity demo of `abi.encodePacked` applied to common DeFi use cases, with a Foundry test suite that reaches **100% coverage** (lines, statements, branches and functions).

Built as part of the Blockchain Accelerator program. The goal is to understand how packed encoding works, where it is safe to use, and where it can bite you.

> **Educational project. Not audited. Do not use in production.**

---

## What is this about?

Both `abi.encode` and `abi.encodePacked` turn Solidity values into `bytes`. The difference is how much space they use:

| | `abi.encode` | `abi.encodePacked` |
|---|---|---|
| Padding | Every value is padded to 32 bytes | No padding, each value uses its real size |
| Size | Larger | Compact |
| Decodable with `abi.decode` | Yes | No |
| Ambiguity with dynamic types | No | Yes |

```solidity
abi.encode(uint16(0x1234), uint16(0x5678));       // 64 bytes (two 32-byte words)
abi.encodePacked(uint16(0x1234), uint16(0x5678)); // 4 bytes: 0x12345678
```

The main use of `encodePacked` is to build unique identifiers through hashes:

```solidity
bytes32 id = keccak256(abi.encodePacked(msg.sender, block.timestamp));
```

---

## The contract: `ABIEncoderDemo`

`src/ABIEncoderDemo.sol` contains 14 external functions. Each one shows a real DeFi scenario.

| Function | Use case | Returns |
|---|---|---|
| `createPoolIdentifier` | Unique pool ID from two tokens and a fee. Tokens are sorted first, so the order of the inputs does not matter | `bytes32` |
| `encodeTradingPosition` | Trading position data plus its hash | `bytes32`, `bytes` |
| `encodeSwapData` | Swap parameters for an external DEX (path, amounts, deadline) | `bytes` |
| `encodeLimitOrder` | Limit order data plus its hash | `bytes32`, `bytes` |
| `encodeYieldPosition` | Yield farming position ID | `bytes32` |
| `encodeFlashLoanData` | Flash loan data with a callback payload | `bytes` |
| `encodeStakingPoolConfig` | Staking pool configuration | `bytes` |
| `createUserMultiPoolHash` | One hash for a user across multiple pools | `bytes32` |
| `encodeYieldStrategy` | Yield strategy (name, pools, weights) | `bytes` |
| `encodeCrossChainBridgeData` | Cross-chain bridge transfer data | `bytes` |
| `encodeTrailingStopOrder` | Trailing stop order data | `bytes` |
| `encodeTakeProfitOrder` | Take profit order data | `bytes` |
| `encodeStopLossOrder` | Stop loss order data | `bytes` |
| `createDeFiTransactionId` | Unique transaction ID (type, user, timestamp, nonce) | `bytes32` |

Most functions end with a constant string (for example `"LIMIT_ORDER_V1"`). It works as a domain separator: two different kinds of data cannot produce the same bytes by accident.

---

## Security notes

- **Collisions with dynamic types.** `encodePacked` does not mark where one dynamic value ends and the next begins. `("a", "bc")` and `("ab", "c")` produce the same bytes. `encodeYieldStrategy` mixes a `string` with two dynamic arrays and returns raw bytes. If you hash that output, use `abi.encode` instead.
- **Safe cases.** `createPoolIdentifier` and the order functions only use fixed-size types, so there is no ambiguity. `createDeFiTransactionId` has one dynamic `string` followed by fixed-size fields, so its total length determines where the string ends.
- **`block.timestamp` is not a deadline.** `encodeTradingPosition` and `encodeStakingPoolConfig` use it only to show the encoding. In a real protocol, pass an explicit `deadline` parameter to reduce front-running risk.
- **Hashes are one-way.** A `positionId` or `poolId` cannot be reversed into its inputs. Store the data separately if you need it later.
- **Not a source of randomness.** `block.timestamp` is predictable and validators can influence it slightly. These IDs are identifiers, not random numbers.

---

## Tests

The suite in `test/ABIEncoderDemo.t.sol` has **30 tests**: 26 unit tests and 4 fuzz tests.

What is covered:

- **Exact encoding.** Every function is compared against the expected `abi.encodePacked` result, including byte lengths.
- **Hashes.** Each returned hash is checked against `keccak256` of the expected data.
- **Reverts.** Length mismatch in `encodeSwapData` and `encodeYieldStrategy`.
- **Edge cases.** Empty arrays, empty callback data, empty strategy inputs.
- **Uniqueness.** Changing a nonce, a fee, a start time, a timestamp or the order of pools changes the result.
- **Token ordering.** `createPoolIdentifier` returns the same ID for `(A, B)` and `(B, A)`.
- **Fuzz tests.** Order independence and fee uniqueness for pool IDs, hash consistency for trading positions, and output length for swap data.

### Coverage

| File | % Lines | % Statements | % Branches | % Funcs |
|---|---|---|---|---|
| `src/ABIEncoderDemo.sol` | 100.00% (50/50) | 100.00% (49/49) | 100.00% (4/4) | 100.00% (14/14) |

---

## Getting started

### Requirements

- [Foundry](https://book.getfoundry.sh/getting-started/installation)

### Install

```bash
git clone --recurse-submodules https://github.com/alchzamb/abi-encoder-demo.git
cd abi-encoder-demo
```

If you cloned without `--recurse-submodules`:

```bash
git submodule update --init --recursive
```

### Build

```bash
forge build
```

### Test

```bash
forge test
```

### Coverage

```bash
forge coverage
```

### Format

```bash
forge fmt
```

---

## Project structure

```
.
├── src/
│   └── ABIEncoderDemo.sol        # Contract with 14 encoding functions
├── test/
│   └── ABIEncoderDemo.t.sol      # 30 tests (unit + fuzz)
├── .github/workflows/test.yml    # CI: fmt check, build, tests
├── foundry.toml
└── remappings.txt
```

---

## Tech stack

- Solidity `0.8.20`
- Foundry (Forge)
- GitHub Actions for CI

---

## Author

**Alex Zambrano Mora**, Blockchain Developer

- GitHub: [github.com/alchzamb](https://github.com/alchzamb)
- LinkedIn: [linkedin.com/in/alexzambrano-web3](https://www.linkedin.com/in/alexzambrano-web3/)

## License

[MIT](LICENSE)