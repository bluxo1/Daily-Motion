# ADR · Evaluate Rattle in an isolated experiment

**Status** Experimental evaluation. The application architecture remains
Flutter/Dart, FastAPI/Python, SQLite and PostgreSQL.

Existing sync correctness depends on owner-scoped access, exact receipts,
ordered cursors, atomic writes and recovery. The pure decisions at those
boundaries are suitable for small correctness experiments. The fall-through
decision remains permission to run the existing reducer under its existing
transaction. Runtime equivalence tests sample the mapping between the model,
portable source and installed application behavior.

## Integration

- The native x86-64 Linux reference executable ran the generated assertion
  harness and reported its results through the process exit status.
  Evaluate a bounded structured protocol only after a verified host program
  and its supported runtime are available.
- The portable experiment exercises a Rust-built DLL in a separate Python
  worker on Windows and a Rust-built CLI on Linux. These exercise the shared
  source and test the lab interfaces. They provide no evidence for Rattle
  C ABI stability, Flutter native distribution or verified foreign calls.
- Flutter iOS and Android need supported mobile targets and native library
  packaging. The current Linux x86-64 target provides a backend-oriented
  lab path. Source or binary integration into Flutter, FastAPI, CI and
  deploy images would require a separate reviewed decision.

## Trust and adoption criteria

The compiler frontend, proof checker/toolchain, build inputs and caches,
and the correspondence of the model to the machine are part of the trust
boundary. Upstream documents known checker and frontend limitations,
qualified guarantees for foreign code and a single-process Linux model.
Maintain source-pinned builds, fresh caches, synthetic inputs and separate
experimental output. Production records and credentials belong in the
existing systems. [Pinned upstream threat model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md)

Upstream identifies stale proof artifacts and frontend bugs as known
risks. The reference compiler also omits borrow, overflow and contract
checks and can skip unsupported library items. A proof can establish an
incorrectly scoped requirement, so reviewing the domain model is part of
the evaluation. This experiment runs project-authored source with synthetic
inputs in isolated process and cache directories. [Pinned stage0 limitations](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/reference/stage0/README.md)

The next evaluation milestone is a whole-program contract check for the
three source kernels on a sufficiently provisioned Linux machine. Include a
negative proof control, source-to-binary evidence and comparable performance
measurements. Before considering adoption, require independent review of
the specifications, qualified toolchain and target support, repeated
reproducibility, a documented maintenance owner and a measurable correctness
benefit. Keep transaction, RLS, synchronization and crash-recovery tests
as acceptance gates for any future integration.
