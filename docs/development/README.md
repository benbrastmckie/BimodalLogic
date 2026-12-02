# Development Documentation

[Back to Documentation](../README.md)

Developer standards, conventions, and contribution guides for the ProofChecker project. These documents
establish coding practices, quality standards, and workflow patterns for contributors.

**Audience**: Developers, contributors, documentation authors

## Documentation Overview

Development documentation is organized into categories for easy navigation. For TODO management
workflow and task lifecycle, see [ProjectInfo/MAINTENANCE.md](../project-info/MAINTENANCE.md).

## Standards and Style

Core standards for code quality and consistency:

| Document | Description |
|----------|-------------|
| [LEAN_STYLE_GUIDE.md](LEAN_STYLE_GUIDE.md) | Comprehensive coding conventions and documentation requirements |
| [REFERENCE_NORMAL_FORM.md](REFERENCE_NORMAL_FORM.md) | The shape of every `## References` block, and the gate baselines a docstring sweep holds constant |
| [TESTING_STANDARDS.md](TESTING_STANDARDS.md) | Test requirements, coverage targets, and test patterns |
| [QUALITY_METRICS.md](QUALITY_METRICS.md) | Quality targets and performance benchmarks |
| [proof-mode-cost-baseline.md](proof-mode-cost-baseline.md) | What the derivation proof mode's scripts cost: the exactly-quadratic `lintro` nesting law, the exactly-linear nested-rewrite law, per-tier figures, a 48-of-109-script acceptance corpus, and the one command that reproduces all of it |
| [proof-mode-transition-systems.md](proof-mode-transition-systems.md) | How a transition system is verified against a TM specification: the finite-theory-at-`ZTime` encoding and the five calculus facts that force it, the safety and liveness rule routes, the three-state handshake first case study, the concrete export/re-verification division of labour with the ModelChecker, and why a Veil frontend is declined for now |
| [proof-mode-adequacy-perpetuity.md](proof-mode-adequacy-perpetuity.md) | Gate one's adequacy verdict on the derivation proof mode — **RE-PLAN**, on 19 registered statements re-proved without citing their reference proofs: 148 script invocations against 82 hand, 4 wins, every entry closed and none needing a term-mode escape; plus the missing-rule list and the one command that reproduces every figure |
| [proof-mode-reach-benchmark.md](proof-mode-reach-benchmark.md) | What the proof mode's leaf closer `lclose` does on the labelled benchmark: 369 of 369 valid rows closed (297 propositional arm, 72 builder arm) and 408 of 408 invalid rows refused, reported as agreement with the dataset's own oracle because the valid labels are selected by the builder arm's engine; the pre-curation `timeout` stratum (268 of 281 closed), the two refused theorems that mark the closer's edge, cost figures, and the one-command reproduction |

## Practical Guides

Hands-on guides for specific development tasks:

| Document | Description |
|----------|-------------|
| [BENCHMARKING_GUIDE.md](BENCHMARKING_GUIDE.md) | Performance benchmarking standards and CI integration |
| [METAPROGRAMMING_GUIDE.md](METAPROGRAMMING_GUIDE.md) | Lean 4 metaprogramming fundamentals for tactics |
| [NONCOMPUTABLE_GUIDE.md](NONCOMPUTABLE_GUIDE.md) | Handling noncomputable definitions and Classical logic |
| [PROPERTY_TESTING_GUIDE.md](PROPERTY_TESTING_GUIDE.md) | Property-based testing patterns and Plausible usage |

## Project Organization

Directory structure and documentation patterns:

| Document | Description |
|----------|-------------|
| [MODULE_ORGANIZATION.md](MODULE_ORGANIZATION.md) | Directory structure and namespace patterns |
| [MODULE_INVARIANTS.md](MODULE_INVARIANTS.md) | The scripted structural gate: what `scripts/check-module-invariants.sh` checks and how to extend it |
| [MODULE_RELOCATION.md](MODULE_RELOCATION.md) | How to move Lean modules: the rewrite classes of `scripts/move-modules.py`, gate-widening order, the traps past moves surfaced, and the pre-move checklist |
| [MODULE_SYSTEM_EVALUATION.md](MODULE_SYSTEM_EVALUATION.md) | Evaluation of adopting the Lean module system: probes on the pinned toolchain, the bottom-up and exposure constraints, the local cost inventory, and the recommended programme order |
| [stability-operator-family.md](stability-operator-family.md) | Evaluation of filing the stability operator `⊡` under the Modal family or in a family of its own: the eight cells both layouts record, the three proved facts weighed, the Open and Nomic operators as instances of the same necessity laws, hosting two necessity operators in cslib, and the cost of the rejected layout |
| [PUBLICATION_REFACTOR.md](PUBLICATION_REFACTOR.md) | The dependency-ordered refactor programme to publication standard: convention map, target layout, templates, measurements, phases and follow-up split |
| [DIRECTORY_README_STANDARD.md](DIRECTORY_README_STANDARD.md) | README documentation standard for directories |

## Contribution Workflow

Guidelines for contributing to the project:

| Document | Description |
|----------|-------------|
| [CONTRIBUTING.md](../../CONTRIBUTING.md) | Contribution guidelines and pull request workflow |
| [VERSIONING.md](VERSIONING.md) | Semantic versioning policy |

## Quality Assurance

Documentation quality and review processes:

| Document | Description |
|----------|-------------|
| [DOC_QUALITY_CHECKLIST.md](DOC_QUALITY_CHECKLIST.md) | Documentation quality assurance checklist |

## Recommended Reading Order

### For New Contributors

1. **[CONTRIBUTING.md](../../CONTRIBUTING.md)** - Start here for contribution workflow
2. **[LEAN_STYLE_GUIDE.md](LEAN_STYLE_GUIDE.md)** - Coding conventions to follow
3. **[TESTING_STANDARDS.md](TESTING_STANDARDS.md)** - Test requirements for PRs

### For Tactic Developers

1. **[METAPROGRAMMING_GUIDE.md](METAPROGRAMMING_GUIDE.md)** - Lean 4 metaprogramming
2. **[LEAN_STYLE_GUIDE.md](LEAN_STYLE_GUIDE.md)** - Tactic documentation conventions
3. **[TESTING_STANDARDS.md](TESTING_STANDARDS.md)** - Testing custom tactics

### For Documentation Authors

1. **[DIRECTORY_README_STANDARD.md](DIRECTORY_README_STANDARD.md)** - README patterns
2. **[DOC_QUALITY_CHECKLIST.md](DOC_QUALITY_CHECKLIST.md)** - Quality requirements
3. **[LEAN_STYLE_GUIDE.md](LEAN_STYLE_GUIDE.md)** - Docstring conventions

## Related Documentation

- [Project Status](../project-info/) - Implementation status and registries
- [User Guides](../user-guide/) - End-user documentation
- [TODO Workflow](../project-info/MAINTENANCE.md) - Task management and git-based history model

---

[Back to Documentation](../README.md)
