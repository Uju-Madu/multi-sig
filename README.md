# Multi-Signature Escrow Service with Enhanced Security

A blockchain-based **multi-signature escrow protocol** designed to enable **secure, trustless transactions** between buyers and sellers. The contract introduces **multi-signatory authorization**, **dispute resolution mechanisms**, and **reputation tracking**, ensuring fairness and transparency for all parties.

---

## Overview

The **Multi-Signature Escrow Service** allows buyers and sellers to transact safely using an escrow system that requires multiple authorized signatories to release funds. It minimizes fraud and ensures that no single entity can unilaterally execute fund releases. Disputes can be raised, reviewed, and resolved through an on-chain process supported by authorized signers.

The system also tracks user reputation, service metrics, and collected fees for transparency and accountability.

---

## Key Features

* **Multi-Signature Fund Release** – Requires a minimum number of authorized signatures before funds are released.
* **Escrow Lifecycle Management** – Supports creation, funding, release, refund, dispute, and resolution states.
* **Dispute Resolution Framework** – Either participant can initiate disputes with valid reasons, ensuring fair mediation.
* **Authorized Signer System** – Only registered signers can participate in fund release or dispute validation.
* **Service Lock Mechanism** – Admin can pause or resume all escrow activities when necessary.
* **Reputation Tracking** – Monitors user history, including escrow completions and dispute frequency.
* **Dynamic Fee System** – Automatically calculates and collects platform fees per transaction.

---

## Escrow Lifecycle

1. **Create Escrow** – Buyer defines seller, amount, expiry block, and transaction description.
2. **Fund Escrow** – Buyer transfers funds into the contract, locking them until release conditions are met.
3. **Sign Release** – Multiple authorized signers must approve before the seller receives funds.
4. **Initiate Dispute** – Either party can initiate a dispute with a valid reason before expiry.
5. **Resolve or Refund** – After dispute resolution or expiration, funds are either released or refunded accordingly.

---

## Core Data Structures

### **Escrows**

Stores key details for each transaction, including:

* Buyer and seller principals
* Amount, service fee, and expiry block
* Escrow state (Created, Funded, Released, Refunded, Disputed, Resolved)
* Multi-signature lists for release and dispute actions

### **Disputes**

Tracks disputes associated with escrows:

* Initiator, reason, and supporting evidence
* Resolution status and block information

### **Authorized Signers**

Registry for approved signers:

* Active status
* Joined block height
* Signature participation count

### **User Reputation**

Tracks user performance across transactions:

* Completed escrows, disputes, and reputation score

---

## Contract Functions

### Public Functions

| Function           | Description                                             |
| ------------------ | ------------------------------------------------------- |
| `create-escrow`    | Initializes a new escrow with defined parameters.       |
| `fund-escrow`      | Buyer funds the escrow with the specified amount.       |
| `sign-release`     | Authorized signers approve fund release to the seller.  |
| `initiate-dispute` | Either participant can raise a dispute before expiry.   |
| `register-signer`  | Admin adds new authorized signers to the registry.      |
| `lock-service`     | Admin locks the entire service to prevent transactions. |
| `unlock-service`   | Admin re-enables service operations.                    |

### Read-Only Functions

| Function            | Description                                                    |
| ------------------- | -------------------------------------------------------------- |
| `get-escrow`        | Fetches details of a specific escrow by ID.                    |
| `get-dispute`       | Retrieves dispute information for a specific escrow.           |
| `get-service-stats` | Returns total escrows, transaction volume, and fee statistics. |

---

## Security Features

* **Admin Verification** – Only contract admin can manage signers and lock/unlock service.
* **Multi-Signature Enforcement** – Requires two or more authorized signers before fund release.
* **Duplicate Signature Prevention** – Each signer can sign only once per action.
* **Service Lock State** – Prevents actions when the system is under maintenance or investigation.
* **Strict Validation Checks** – Validates description, reasons, expiry blocks, and fund amounts.

---

## Error Codes

| Code  | Description                  |
| ----- | ---------------------------- |
| `400` | Admin-only operation         |
| `401` | Unauthorized signer          |
| `402` | Escrow not found             |
| `403` | Insufficient balance         |
| `404` | Invalid amount               |
| `405` | Escrow already funded        |
| `406` | Escrow not funded            |
| `407` | Escrow expired               |
| `408` | Escrow not yet expired       |
| `409` | Funds already released       |
| `410` | Active dispute exists        |
| `411` | No active dispute            |
| `412` | Invalid signer               |
| `413` | Service currently locked     |
| `414` | Insufficient signatures      |
| `415` | Duplicate signature detected |
| `416` | Invalid description          |
| `417` | Invalid dispute reason       |

---

## Metrics Tracked

* Total number of escrows created
* Total transaction volume processed
* Total service fees collected
* Current service lock state

---

## License

This contract is released under the **MIT License**, enabling open collaboration and modification for educational or production use.

