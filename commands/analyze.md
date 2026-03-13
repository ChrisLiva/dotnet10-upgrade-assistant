---
description: Analyze a .NET 8 codebase for .NET 10 upgrade issues
allowed-tools: Bash(*), Read, Write, Edit, Grep, Glob, Agent, LSP
---

# .NET 10 Upgrade Analysis

You are running a comprehensive .NET 10 upgrade analysis. Follow these phases exactly.

## Phase 1: Run the breaking-change scanner

Execute the bash scanner script to detect common breaking change patterns:

```
bash ${CLAUDE_PLUGIN_ROOT}/scripts/scan-breaking-changes.sh .
```

Capture the text output. This contains regex-detected issues across the codebase.

## Phase 2: Dispatch specialized agents in parallel

Launch ALL FOUR of the following agents simultaneously using the Agent tool. Pass the scanner results as context to each agent so they can focus their deeper analysis. Each agent should also independently explore the codebase for issues in their domain.

### Agent 1: api-breaking-changes
Prompt: "Analyze this .NET 8 codebase for .NET 10 API breaking changes. The bash scanner found these initial issues: [paste scanner results]. Perform deeper analysis of ASP.NET Core, Core .NET libraries, serialization, cryptography, networking, and extensions breaking changes. Check for behavioral changes that regex can't catch. Report findings as JSON array with fields: category, severity (High/Medium/Low), title, file, line, description, suggestedFix."

### Agent 2: efcore-upgrade
Prompt: "Analyze this .NET 8 codebase for EF Core 10 breaking changes. The bash scanner found these initial issues: [paste scanner results]. Perform deeper analysis of DbContext configurations, migration files, LINQ queries using Contains/parameterized collections, ExecuteUpdate usage, complex type mappings, DateTimeOffset handling, and Azure SQL JSON column changes. Report findings as JSON array with fields: category, severity (High/Medium/Low), title, file, line, description, suggestedFix."

### Agent 3: dependency-checker
Prompt: "Check all NuGet package dependencies in this .NET 8 codebase for .NET 10 compatibility. Parse all .csproj files and Directory.Packages.props if present. For each package, determine if a .NET 10 compatible version exists. Also check all Dockerfiles and docker-compose files for .NET 8 base image references that need updating. Report findings as JSON array with fields: category, severity (High/Medium/Low), title, file, line, description, suggestedFix."

### Agent 4: sdk-config
Prompt: "Analyze this .NET 8 codebase for SDK and MSBuild breaking changes in .NET 10. Check project files, global.json, Directory.Build.props, solution files, and NuGet configuration. Look for: TFM updates needed, PackageReference without versions, solution format changes, workload configuration, NuGet audit changes, and other SDK behavioral changes. Report findings as JSON array with fields: category, severity (High/Medium/Low), title, file, line, description, suggestedFix."

## Phase 3: Compile the upgrade report

After all agents complete, combine ALL findings (from the bash scanner AND all four agents). Deduplicate any overlapping findings. Then write a comprehensive report to `upgrade-report.md` in the project root with this structure:

```markdown
# .NET 10 Upgrade Report

**Generated:** [current date]
**Project:** [project root directory name]

## Executive Summary

- **Critical (High):** X issues
- **Warning (Medium):** Y issues
- **Info (Low):** Z issues
- **Total:** N issues

## Recommended Upgrade Order

1. Update TFM and SDK version
2. Update NuGet packages
3. Fix breaking API changes
4. Update EF Core code
5. Update Docker/container configurations
6. Address behavioral changes

---

## High Priority Issues

[For each High severity finding:]
### [title]
- **File:** `[file]:[line]`
- **Category:** [category]
- **Description:** [description]
- **Suggested Fix:** [suggestedFix]

---

## Medium Priority Issues

[Same format for Medium severity findings]

---

## Low Priority Issues

[Same format for Low severity findings]

---

## Dependency Compatibility

| Package | Current Version | .NET 10 Compatible | Action Required |
|---------|----------------|--------------------|-----------------|
[Table of all NuGet packages and their compatibility status]

## Docker/Container Updates

[List all Docker image references that need updating]

## Next Steps

[Prioritized checklist of actions to take]
```

After writing the file, tell the user: "Upgrade analysis complete. Report written to `upgrade-report.md`. Here's the executive summary:" and then show the summary counts and top 5 highest priority issues.
