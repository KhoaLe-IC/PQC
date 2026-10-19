# Lesson 1 — Understand the task before designing

[Start here](README.md) · [Next lesson](02_From_functions_to_SoC.md)

**Goal:** explain what the system receives, what it produces, and why there are three operations. We will not study mathematics or RTL today.

## 1. One example throughout the lessons

**Learning example:** Lan sends Minh the message `Allow update to version 2`. Minh wants to check whether the received content matches what Lan signed.

Think of a digital signature as a piece of data accompanying a message so the recipient can check it. This analogy explains its purpose; a digital signature is not a picture of a handwritten signature or a stamp that can be attached to any document.

**From the standard:** FIPS 205 specifies SLH-DSA, a hash-based signature algorithm derived from SPHINCS+. Signatures support authentication and detection of data modifications. [Source: NIST FIPS 205](https://csrc.nist.gov/pubs/fips/205/final).

In this example, the message remains readable. Signing is not a way to hide its contents.

## 2. Three main operations

| Name | Initial understanding |
|---|---|
| KeyGen | Generate a key pair |
| Sign | Use the secret key to generate a signature for a message |
| Verify | Use the public key to check the message and signature |

The secret key is abbreviated **SK**; the public key is **PK**. Lan keeps SK secret. Minh obtains the corresponding PK through a trusted distribution method. Receiving an arbitrary PK from a sender is not enough to establish that it belongs to Lan.

```mermaid
flowchart TD
    KG["KeyGen"] --> SK["SK: kept secret by Lan"]
    KG --> PK["PK: used by Minh for verification"]
    M["Message"] --> S["Sign"]
    SK --> S
    S --> SIG["Signature"]
    M --> V["Verify"]
    SIG --> V
    PK --> V
    V --> R["Valid or invalid"]
```

Read from top to bottom: generate keys first; signing uses SK; verification uses PK. The diagram shows only the main data items. A complete API also addresses configuration, context, and randomness; those are topics for later. [Reference: FIPS 205, Sections 9–10](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf).

## 3. Follow one use of the system

**Learning example:**

1. Lan prepares a test key pair.
2. Lan signs the message about version 2.
3. Minh receives the message and signature, then verifies them using the known PK.
4. In a second test, we change the message to version 3 but keep the original signature. The expected result is invalid.

Do not confuse “verification succeeded” with “the software update is definitely good.” The application still decides whether to allow the update. In this lesson, we only observe the signature verification result.

## 4. Where does your project fit?

**Project proposal for discussion:** build a system on Artix-7 that performs some or all of these three operations. The required operations have not yet been confirmed.

```mermaid
flowchart LR
    A["Test data"] --> B["System on FPGA"]
    B --> C["Results to compare"]
```

For now, you can treat the FPGA system as an unopened box. First describe what the box must do. Lesson 2 will introduce the CPU and hardware organization.

Three names that can be confusing:

- **FIPS 205:** the standard to consult.
- **SLH-DSA:** the algorithm being implemented.
- **Artix-7:** the FPGA platform intended to host your design.

## 5. Check your understanding

Try answering before reading the hints:

1. Does Minh need Lan's SK to verify a signature?
2. What does Sign produce?
3. Why test a modified message?
4. Do we already know which operations must run on the FPGA?

**Answer hints:** (1) No; he uses the corresponding PK. (2) A signature. (3) To check whether the system detects the modification in that test case. (4) No; confirm this with the person assigning the project.

## 6. A small task for today

Write three sentences in your own words:

> KeyGen is used to …
>
> Sign receives … and produces …
>
> Verify receives … and returns …

Then add: “My proposed project will …; the open question is …”. If you can do this, you have enough background to move on to Lesson 2.

**Not needed yet:** tree structures, WOTS+, FORS, hash equations, and processing cycle counts.
