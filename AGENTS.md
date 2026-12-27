# Project Overview

- **project-name**: SpdxWorkflows
- **organization**: DEMA Consulting
- **project-tagline**: Standard SpdxTool workflows for SBOMs
- **description**: SpdxWorkflows is a collection of standard [SpdxTool](https://github.com/demaconsulting/SpdxTool)
  workflow YAML files that capture build-tool version information and add build-tool packages (.NET SDK, Clang, GCC,
  MSBuild, NuGet, VSTest, IAR EW ARM) to SPDX software bills of materials, plus a workflow that enriches a package
  from a NuGet package's own SPDX document. Callers reference the workflows by release URL and integrity hash, or
  through the content-only NuGet package. C# MSTest V4 tests run each tested workflow with
  `dotnet spdx-tool run-workflow`; `EnhancePackageFromNugetSpdx` has no CI test yet (it needs a NuGet package with an
  embedded SPDX document in the local cache), so its requirement is commented out in `requirements.yaml`.
- **languages**: YAML (the workflows), C# (the tests)
- **technologies**: SpdxTool, .NET, MSTest V4
- **packages**: NuGet package `DemaConsulting.SpdxWorkflows` (content-only: it carries the root `*.yaml` workflow
  files as content files; no assemblies and no tool command)
- **dotnet**: the package is `netstandard2.0` content with no code; the tests target `net10.0` (.NET 10 or later)
- **tests**: MSTest V4, `net10.0`, in `test/DemaConsulting.SpdxWorkflows.Tests/`: one test class per workflow
  (for example `GetDotNetVersion.cs`, `AddNugetPackage.cs`) on the shared `WorkflowTest.cs` and `Runner.cs` helpers;
  test categories `AnyOS`, `Windows`, and `Linux` select the tests a platform runs
- **naming**: requirement IDs `SPWF-{GET|ADD|ENH|DOC|SBOM}-NNN` (Get version, Add package, Enhance package, document
  compilation, package SBOM); test names `{Workflow}_{Scenario}_{ExpectedBehavior}` (for example
  `GetDotNetVersion_OnAnyOS_ReturnsVersion`)
- **self-hosted-tool**: none

# Project Structure

SpdxWorkflows has no `src/` tree: the product is the root `*.yaml` workflow files (published by release URL) and the
`pack/` project that wraps them in the NuGet package. It has no SysML2 model and no design, verification, or
ReviewMark configuration, so `docs/` holds only the PrintMark collections and the shared theme.

```text
├── *.yaml                  # the SpdxTool workflows (Add*, Get*, Enhance*)
├── docs/
│   ├── build_notes/
│   ├── requirements_doc/
│   ├── requirements_report/
│   ├── theme/
│   └── user_guide/
├── pack/                   # DemaConsulting.SpdxWorkflows content-only NuGet package
├── scripts/
└── test/
    └── DemaConsulting.SpdxWorkflows.Tests/
```

# Language and Spelling (ALL Agents)

Always use **US English** spelling in all output (code, comments, documentation,
commit messages, and reports).

# Reference Template

This repository follows a reference template for structure and file conventions.

- **template-url**: `https://github.com/demaconsulting/Agents/raw/refs/heads/template`
- **Repository map**: `{template-url}/repository-map.md`
- **Template files**: `{template-url}/{file-path}` for files described in the map; `AGENTS.md`, `.github/`, and
  `scripts/` come from the Agents release zip instead

# Codebase Navigation (ALL Agents)

When working with source code, design, or requirements artifacts, query the SysML2
architecture model under `docs/sysml2/` first (see the `sysml2tools-query` skill) to
understand software structure, purpose, and relationships. Fall back to
`docs/design/introduction.md` for the human-facing narrative, folder layout, and
companion artifact locations, and use it as the primary map when the model doesn't
yet cover something. SpdxWorkflows has neither a SysML2 model nor design documents: the root `*.yaml` workflows,
`requirements.yaml`, and `test/` are the structure.

# Key Configuration Files

- **`.config/dotnet-tools.json`** - Local tool manifest for Continuous Compliance tools
- **`.editorconfig`** - Code formatting rules
- **`.fileassert.yaml`** - FileAssert checks of the built documents, the package, and the package SBOMs
- **`.versionmark.yaml`** - Tool version capture definitions (VersionMark)
- **`.textlint.yaml`** - Spell-check configuration and technical term dictionary (TextLint)
- **`.lintmark.yaml`** - Markdown formatting rules (LintMark)
- **`.yamllint.yaml`** - YAML lint rules (`dotnet yamllint`; see `dotnet yamllint help`)
- **`requirements.yaml`** - The requirements file (all workflow requirements, linked to tests)
- **`*.yaml`** (root) - The SpdxTool workflow files; callers pin them by release URL and integrity hash
- **`fix.ps1`** - Applies the auto-fixers (dotnet format, LintMark, YAML); a fixer run always exits 0.
- **`build.ps1`** - Builds the solution and runs the tests (`-All` is the full build).
- **`lint.ps1`** - Runs the lint checks (`-All` is the CI merge gate).
- **`AGENT-NOTES.md`** - Facts agents discovered in this repository; the orchestrator agent alone manages its entries
  (template-sync may only create the file or restore missing section headings).
- **`scripts/ProjectScripts.psm1`** - PowerShell module with the scoping logic the three scripts share.
  Delivered by the Agents release zip and shared verbatim across repositories: never edit it here
  (see *Project Scripts*).

# Standards Application (ALL Agents Must Follow)

Before any work, read and apply the relevant standards from `.github/standards/` per this matrix:

- **Any code**: `coding-principles.md`
- **C# code**: `coding-principles.md`, `csharp-language.md`
- **C++ code**: `coding-principles.md`, `cpp-language.md`
- **Any tests**: `testing-principles.md`
- **C# tests**: `testing-principles.md`, `csharp-testing.md`
- **C++ tests**: `testing-principles.md`, `cpp-testing.md`
- **Requirements**: `requirements-principles.md`, `software-items.md`, `reqstream-usage.md`
- **Design docs**: `software-items.md`, `design-documentation.md`, `technical-documentation.md`
- **Verification docs**: `software-items.md`, `verification-documentation.md`, `technical-documentation.md`
- **Review configuration**: `software-items.md`, `reviewmark-usage.md`
- **Software structure**: `sysml2-modeling.md`
- **Any documentation**: `technical-documentation.md`
- **Diagrams in documentation**: `diagram-documentation.md` (and the `canvasnet` skill for tooling)
- **Reading PDF or Office documents**: the `docdown` skill
- **Producing or restyling PDF documents** (`printmark.yaml`, themes, cover, TOC, PM diagnostics): the `printmark` skill
  (and `technical-documentation.md` for the document structure)
- **Project scripts** (changing `build.ps1`, `lint.ps1`, `fix.ps1`, or `scripts/`): `project-scripts.md`

Load only the standards your task needs.

# Agent Delegation Guidelines

Handle simple tasks directly; delegate to specialized agents only for:

- **Pre-PR lint cleanup** (fix all lint issues before pull request) → Call the lint-fix agent
- **Scoped fixes with no new user-visible behavior** (PR review comments, doc
  corrections, known bug fixes with defined root cause) → Call the developer agent
- **Light quality checking** (basic validation) → Call the quality agent
- **Any change introducing new user-visible behavior** (features, enhancements,
  new commands or options) → Call the implementation agent
- **Formal bug resolution** (complex debugging, unknown root cause) → Call the implementation agent
- **Formal reviews** (compliance verification, detailed analysis) → Call the formal-review agent
- **Structural audit**: (repository layout vs. template) → Call the template-sync agent
- **Implementation planning only** (review a plan before committing to implementation) → Call the planning agent

# Agent Reporting (Specialized Agents Must Follow)

Specialized agents MUST generate a completion report:

1. Save to `.agent-logs/{agent-name}-{subject}-{unique-id}.md`
   where `{subject}` is a kebab-case task summary (max 5 words) and
   `{unique-id}` is a short unique suffix (e.g., 8-char hex or timestamp)
2. Start with `**Result**: (SUCCEEDED|FAILED|INCOMPLETE)` as the first metadata field
3. Include the agent-specific report sections defined in each agent's prompt
4. Return the summary to the caller, naming any surprise that cost effort (tool quirk, false positive, or a gap in
   the agents or standards) so the orchestrator can record it

Result semantics for orchestrator decision-making:

- **SUCCEEDED**: Work completed and all quality gates applicable to that agent's scope met
- **FAILED**: Work could not be completed or quality gates not met
- **INCOMPLETE**: Work cannot proceed without information only the user can
  provide (implementation, planning, and template-sync agents)

# Formatting (After Making Changes)

After making changes, run the auto-fix pass. It **always exits 0**; do not respond to its output.

```pwsh
pwsh ./fix.ps1 -Changed   # during development: only the fixers for the changed file types
pwsh ./fix.ps1 -All       # everything; run before the pull request
```

Full lint compliance is a **pre-PR step**: invoke the lint-fix agent once before the pull request.

## CI Quality Tools

CI runs `lint.ps1 -All` which checks: lintmark, textlint, yamllint, doc-sets, dotnet format,
reqstream, and versionmark (SpdxWorkflows has no ReviewMark or SysML2 configuration).

# Efficient Validation (ALL Agents)

Full `build.ps1 -All` and `lint.ps1 -All` runs can take many minutes: run them once, not after every edit.

- **While iterating**, use `-Changed` (or `lint.ps1`/`fix.ps1 -Check`, or `build.ps1 -Project` where the repository's
  `build.ps1 -Help` lists it) so only the affected work runs; add `-DryRun` to see the selection without running
  anything
- **Before handing back**, run the full gates your agent requires once (`build.ps1 -All`,
  `lint.ps1 -All`); re-run them only if you change files after they pass
- **Documentation-only changes** need no build
- Scripts and DEMA tools are self-describing: run a script with no arguments (e.g. `pwsh ./build.ps1`) for its
  options, and `dotnet <tool> --help` / `dotnet <tool> help <topic>` before reading tool source; never guess
- Never report a targeted check as the full gate - state which full gates ran in your report

# Scope Discipline (ALL Agents Must Follow)

- Never read, lint, or modify files in a `generated/` folder (build outputs)
- Modify only files the task requires; list them before changing anything and justify any file outside that list
- No speculative refactoring or drive-by fixes: report pre-existing issues in files you are not modifying

# Right-Sized Work (ALL Agents)

Work in steps, one pull request each unless the user combines them. A step is one coherent capability that can be tried,
reviewed and accepted alone (never a layer, file, or chore), built and verified in one agent pass: typically a few
hundred to a few thousand changed lines including tests and docs; at most one subsystem of new design. Merge steps
whose process (planning, gates, review) outlasts their work or that are not usable alone; split only steps too big for
one pass or mixing independent capabilities. A YAML linter is 2-4 steps (parser + rule engine + first rules + CLI;
remaining rules; fix/format mode; config compatibility and docs), not 20; a multi-user GUI operating system is dozens.

# Protected Configuration Files

Modify these only when the task requires it, preserving the design intent documented in their header comments:

- `.textlint.yaml`, `.editorconfig`
- `.lintmark.yaml`, `.yamllint.yaml`
- `requirements.yaml`
- The root `*.yaml` workflow files (`Add*`, `Get*`, `Enhance*`): callers pin them by release URL and integrity hash,
  so change them only by hand and never with a fixer

# Project Scripts

`build.ps1`, `lint.ps1`, and `fix.ps1` belong to the project: extend them as it grows. Add project-specific
steps, update tool versions, and add optional parameters that focus a run (for example one library in a
multi-library repository, or headless tests without GUI automation). Two rules keep them trustworthy:

- No arguments must still print the usage and exit 1, and `-All` must still do the script's full job (CI and the
  agents rely on that); slow or environment-dependent test tiers may be opt-in switches of `build.ps1`.
- Never remove or weaken a check to make lint or tests pass.

The shared scoping logic lives in `scripts/ProjectScripts.psm1`, delivered by the Agents release zip (extracted into the
repository root; source of truth: `src/scripts/ProjectScripts.psm1` in the Agents repository) and byte-identical to
that copy: never edit it in a repository. Repository-specific
behavior belongs in the scripts' `[PROJECT-SPECIFIC]` blocks. See `project-scripts.md`.

# Continuous Compliance Overview

This repository follows the [Continuous Compliance](https://github.com/demaconsulting/ContinuousCompliance)
approach. Tools: **ReqStream** (requirements traceability), **ReviewMark** (file review enforcement),
**BuildMark** (tool versions), **VersionMark** (version tracking).

# SpdxWorkflows Specifics

## Requirements

- All requirements MUST be linked to tests
- Not all tests need to be linked to requirements (tests may exist for corner cases, etc.)
- Enforced in CI by the enforcing ReqStream pass of the Build Documents job
  (`dotnet reqstream --requirements requirements.yaml --tests "test-results/**/*.trx" --enforce`)
- When adding features: add requirement + link to test

## Testing

- **Test Naming**: `WorkflowName_Scenario_ExpectedBehavior` for workflow tests
- **Test Framework**: Uses MSTest V4 for testing
- **Test Location**: `test/DemaConsulting.SpdxWorkflows.Tests/`
- Tests run the YAML workflow files via `dotnet spdx-tool run-workflow`

## Code Style

- **YAML Workflows**: Use YAML comments (`#`) for literate-style documentation
- **C# Tests**: File-scoped namespaces, 4-space indent, XML docs on all members
- **String Formatting**: Use interpolated strings ($"") for clarity

## Build and Test

No Node, npm, or Python is needed: every tool is a local dotnet tool restored by `dotnet tool restore`.

```bash
# Build and run the workflow tests for this platform (AnyOS plus Windows or Linux)
pwsh ./build.ps1 -All

# Apply the auto-fixers (LintMark, YamlLint, dotnet format), then run all linters
pwsh ./fix.ps1 -Changed
pwsh ./lint.ps1 -All
```

`fix.ps1` never rewrites the published root workflow files (`Add*.yaml`, `Get*.yaml`, `Enhance*.yaml`): callers
pin them by release URL and integrity hash, so change them only by hand.

## Documentation

- **User Guide**: `docs/user_guide/`
- **README.md**: Usage guide for the workflows
- **CONTRIBUTING.md**: Contribution guidelines
- **SECURITY.md**: Security policy and vulnerability reporting
- **CODE_OF_CONDUCT.md**: Community standards and conduct expectations
- **Requirements**: `requirements.yaml` -> generated by ReqStream into the Requirements and Trace Matrix documents
- **Build Notes**: Generated by BuildMark
- **CHANGELOG.md**: Not present - changes are captured in the generated build notes

## Markdown Link Style

- **AI agent markdown files** (`.github/agents/*.md`): Use inline links `[text](url)` so URLs are visible in agent
  context
- **README.md**: Use reference-style links `[text][ref]` with `[ref]: url` at document end
- **All other markdown files**: Use reference-style links `[text][ref]` with `[ref]: url` at document end

## Package and SBOMs

`pack/DemaConsulting.SpdxWorkflows.csproj` builds the content-only package from
`pack/DemaConsulting.SpdxWorkflows.nuspec`. SbomMark embeds a CycloneDX and an SPDX SBOM in it during `dotnet pack`; CI
verifies, checks, and extracts them and asserts them with FileAssert (tag `sbommark`).
