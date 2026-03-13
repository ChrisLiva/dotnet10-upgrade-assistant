# dotnet10-upgrade-assistant

A Claude Code plugin that helps upgrade .NET 8 codebases to .NET 10 by detecting breaking changes, checking dependency compatibility, and providing prioritized migration guidance.

## Prerequisites

- **Claude Code** — with plugin support enabled

## Installation

```bash
claude --plugin-dir /path/to/dotnet10-upgrade-assistant
```

Or copy the plugin directory to your Claude Code plugins location.

## Usage

Run the analyze command from within a .NET 8 project:

```
/dotnet10-upgrade-assistant:analyze
```

This will:

1. **Scan** the codebase using regex patterns to detect common .NET 10 breaking change patterns
2. **Analyze** the codebase with 4 specialized agents running in parallel:
   - **api-breaking-changes** — ASP.NET Core, Core .NET, serialization, cryptography, networking, extensions
   - **efcore-upgrade** — Entity Framework Core 10 breaking changes
   - **dependency-checker** — NuGet package compatibility and Docker image updates
   - **sdk-config** — SDK, MSBuild, and project file configuration changes
3. **Report** all findings to `upgrade-report.md` with prioritized issues and suggested fixes

## What It Checks

### Breaking Changes (80+ patterns)

- ASP.NET Core 10 (WebHostBuilder obsolete, WithOpenApi deprecated, etc.)
- Core .NET libraries (AsyncEnumerable conflicts, BufferedStream changes, etc.)
- Entity Framework Core 10 (JSON column types, parameterized collections, DateTimeOffset, etc.)
- Serialization (System.Text.Json property conflicts, XmlSerializer changes)
- Cryptography (OpenSSL macOS changes, env variable renames)
- Networking (HTTP/3 trimming, MailAddress validation)
- SDK/MSBuild (TFM updates, PackageReference versions, NuGet audit)

### Dependencies

- NuGet package .NET 10 compatibility
- Docker base image version updates (Dockerfile, docker-compose)
- Build argument version references

### Project Configuration

- Target framework moniker updates
- global.json SDK version
- Directory.Build.props / Directory.Packages.props
- CI/CD pipeline configurations

## Output

The plugin writes `upgrade-report.md` to the project root containing:

- Executive summary with issue counts by severity
- Recommended upgrade order
- Detailed findings organized by priority (High → Medium → Low)
- Dependency compatibility table
- Docker/container update checklist
- Prioritized next steps

## Project Scope

Focused on **Web API**, **Console**, and **Library** .NET project types. Does not cover WPF or WinForms specific changes.
