#!/bin/bash
# scan-breaking-changes.sh
# Scans a .NET 8 codebase for patterns affected by .NET 10 breaking changes.
# Outputs findings as structured text for Claude Code to parse.
#
# Usage: bash scan-breaking-changes.sh [project-root]

set -euo pipefail

PROJECT_ROOT="${1:-.}"
COUNT=0

finding() {
  local category="$1"
  local severity="$2"
  local title="$3"
  local description="$4"
  local file="$5"
  local line="$6"
  local match="$7"

  file="${file#"$PROJECT_ROOT/"}"
  COUNT=$((COUNT + 1))

  echo "---"
  echo "Category: $category"
  echo "Severity: $severity"
  echo "Title: $title"
  echo "Description: $description"
  echo "File: $file"
  echo "Line: $line"
  echo "Match: $match"
}

scan() {
  local category="$1"
  local severity="$2"
  local title="$3"
  local description="$4"
  local pattern="$5"
  local include="$6"

  while IFS=: read -r file line match; do
    [ -z "$file" ] && continue
    finding "$category" "$severity" "$title" "$description" "$file" "$line" "$match"
  done < <(grep -rn --include="$include" -E "$pattern" "$PROJECT_ROOT" 2>/dev/null || true)
}

echo "Scanning $PROJECT_ROOT for .NET 10 breaking change patterns..." >&2

# --- TARGET FRAMEWORK MONIKER ---

scan "SDK/Config" "High" \
  "Target Framework needs update to net10.0" \
  "Project targets .NET 8. Update TargetFramework to net10.0." \
  "<TargetFramework>net8\.0</TargetFramework>" "*.csproj"

scan "SDK/Config" "High" \
  "Target Frameworks includes net8.0" \
  "Multi-target project includes net8.0. Add or replace with net10.0." \
  "<TargetFrameworks>.*net8\.0" "*.csproj"

# --- DOCKER / CONTAINER IMAGES ---

scan "Containers" "High" \
  "Docker base image references .NET 8" \
  "Docker image uses .NET 8. Update to .NET 10 images. Note: .NET 10 defaults to Ubuntu-based images instead of Debian." \
  "mcr\.microsoft\.com/dotnet/(aspnet|sdk|runtime):8\.0" "Dockerfile*"

scan "Containers" "High" \
  "Docker Compose references .NET 8 image" \
  "Docker Compose uses .NET 8 image. Update to .NET 10." \
  "mcr\.microsoft\.com/dotnet/(aspnet|sdk|runtime):8\.0" "*.yml"

scan "Containers" "High" \
  "Docker Compose references .NET 8 image" \
  "Docker Compose uses .NET 8 image. Update to .NET 10." \
  "mcr\.microsoft\.com/dotnet/(aspnet|sdk|runtime):8\.0" "*.yaml"

scan "Containers" "Medium" \
  "Docker build arg references .NET 8 version" \
  "Build argument references .NET 8 version. Update to 10.0." \
  "DOTNET_VERSION.*8\.0|NET_VERSION.*8\.0" "Dockerfile*"

# --- ASP.NET CORE ---

scan "ASP.NET Core" "High" \
  "WebHostBuilder is obsolete in .NET 10" \
  "WebHostBuilder, IWebHost, and WebHost are obsolete. Migrate to WebApplicationBuilder/WebApplication (minimal hosting)." \
  "new\s+WebHostBuilder|WebHost\.CreateDefaultBuilder|IWebHost\b" "*.cs"

scan "ASP.NET Core" "Medium" \
  "WithOpenApi extension method is deprecated" \
  "WithOpenApi() is deprecated in .NET 10. Use the built-in OpenAPI support with AddOpenApi() and MapOpenApi() instead." \
  "\.WithOpenApi\(" "*.cs"

scan "ASP.NET Core" "Medium" \
  "IActionContextAccessor is obsolete" \
  "IActionContextAccessor and ActionContextAccessor are obsolete in .NET 10. Use IHttpContextAccessor instead." \
  "IActionContextAccessor|ActionContextAccessor" "*.cs"

scan "ASP.NET Core" "Medium" \
  "Razor runtime compilation is obsolete" \
  "Razor runtime compilation is obsolete in .NET 10. Use build-time compilation instead." \
  "AddRazorRuntimeCompilation|UseRazorRuntimeCompilation|Microsoft\.AspNetCore\.Mvc\.Razor\.RuntimeCompilation" "*.cs"

scan "ASP.NET Core" "Low" \
  "IPNetwork/KnownNetworks usage is obsolete" \
  "IPNetwork and ForwardedHeadersOptions.KnownNetworks are obsolete. Use System.Net.IPNetwork instead." \
  "Microsoft\.AspNetCore\.HttpOverrides\.IPNetwork|KnownNetworks\.Add" "*.cs"

scan "ASP.NET Core" "Low" \
  "IncludeOpenAPIAnalyzers property is deprecated" \
  "IncludeOpenAPIAnalyzers MSBuild property and MVC API analyzers are deprecated." \
  "<IncludeOpenApiAnalyzers>|<IncludeOpenAPIAnalyzers>" "*.csproj"

scan "ASP.NET Core" "Low" \
  "Microsoft.Extensions.ApiDescription.Client is deprecated" \
  "Microsoft.Extensions.ApiDescription.Client package is deprecated in .NET 10." \
  "Microsoft\.Extensions\.ApiDescription\.Client" "*.csproj"

# --- CORE .NET LIBRARIES ---

scan "Core .NET" "Medium" \
  "BufferedStream.WriteByte flush behavior changed" \
  "BufferedStream.WriteByte no longer performs implicit flush in .NET 10. If you rely on auto-flushing behavior, add explicit Flush() calls." \
  "BufferedStream.*\.WriteByte" "*.cs"

scan "Core .NET" "Medium" \
  "AsyncEnumerable may conflict with System.Linq.AsyncEnumerable" \
  "System.Linq.AsyncEnumerable is now included in core libraries. Third-party AsyncEnumerable extensions may cause ambiguous reference errors." \
  "using\s+System\.Linq\.Async|AsyncEnumerable\." "*.cs"

scan "Core .NET" "Low" \
  "FilePatternMatch.Stem is now non-nullable" \
  "FilePatternMatch.Stem changed from nullable to non-nullable. Remove null checks or update code accordingly." \
  "FilePatternMatch.*\.Stem" "*.cs"

scan "Core .NET" "Low" \
  "SIGTERM handler behavior changed" \
  ".NET runtime no longer provides default termination signal handlers. If you rely on default SIGTERM handling, register your own handler." \
  "AppDomain\.CurrentDomain\.ProcessExit|Console\.CancelKeyPress|PosixSignalRegistration" "*.cs"

# --- EXTENSIONS ---

scan "Extensions" "Medium" \
  "BackgroundService.ExecuteAsync behavior changed" \
  "BackgroundService now runs all of ExecuteAsync as a Task. Exceptions in ExecuteAsync will now be observed differently." \
  ":\s*BackgroundService|class\s+\w+\s*:\s*BackgroundService" "*.cs"

scan "Extensions" "Medium" \
  "Configuration null value handling changed" \
  "Null values are now preserved in configuration instead of being removed. This may affect configuration override behavior." \
  "\.GetSection\(.*\)\.Value\s*==\s*null|configuration\[.*\]\s*==\s*null|\.Exists\(\)" "*.cs"

scan "Extensions" "Low" \
  "ProviderAliasAttribute moved assembly" \
  "ProviderAliasAttribute moved to Microsoft.Extensions.Logging.Abstractions assembly. Update using statements if referencing directly." \
  "ProviderAliasAttribute" "*.cs"

scan "Extensions" "Medium" \
  "GetKeyedService/GetKeyedServices AnyKey behavior fixed" \
  "Fix issues in GetKeyedService() and GetKeyedServices() with AnyKey. Behavior has changed for keyed service resolution." \
  "GetKeyedService|GetKeyedServices|FromKeyedServices|ServiceKey" "*.cs"

# --- CRYPTOGRAPHY ---

scan "Cryptography" "Medium" \
  "OpenSSL on macOS no longer supported for primitives" \
  "OpenSSL cryptographic primitives are not supported on macOS in .NET 10. Use platform-native APIs instead." \
  "OpenSsl|SafeEvpPKeyHandle" "*.cs"

scan "Cryptography" "Low" \
  "DOTNET_OPENSSL_VERSION_OVERRIDE renamed" \
  "Environment variable renamed from DOTNET_SYSTEM_SECURITY_OPENSSL_VERSION to DOTNET_OPENSSL_VERSION_OVERRIDE." \
  "DOTNET_SYSTEM_SECURITY_OPENSSL_VERSION" "*.cs"

scan "Cryptography" "Low" \
  "DOTNET_OPENSSL_VERSION_OVERRIDE renamed" \
  "Environment variable renamed to DOTNET_OPENSSL_VERSION_OVERRIDE." \
  "DOTNET_SYSTEM_SECURITY_OPENSSL_VERSION" "*.yml"

# --- SERIALIZATION ---

scan "Serialization" "Medium" \
  "System.Text.Json property name conflict checking" \
  "System.Text.Json now checks for property name conflicts. Duplicate JSON property names that were silently accepted will now throw." \
  "JsonPropertyName|JsonSerializerOptions|System\.Text\.Json" "*.cs"

scan "Serialization" "Medium" \
  "XmlSerializer no longer ignores Obsolete properties" \
  "XmlSerializer no longer ignores properties marked with ObsoleteAttribute. Previously skipped properties will now be serialized." \
  "XmlSerializer|XmlElement|XmlAttribute.*Obsolete|Obsolete.*Xml" "*.cs"

# --- NETWORKING ---

scan "Networking" "Low" \
  "HTTP/3 disabled with PublishTrimmed" \
  "HTTP/3 support is disabled by default when using PublishTrimmed in .NET 10." \
  "<PublishTrimmed>true</PublishTrimmed>" "*.csproj"

scan "Networking" "Low" \
  "MailAddress validation stricter for consecutive dots" \
  "MailAddress now enforces validation for consecutive dots in email addresses." \
  "new\s+MailAddress|MailAddress\.TryCreate" "*.cs"

# --- INTEROP ---

scan "Interop" "Medium" \
  "Single-file native library search path changed" \
  "Single-file apps no longer look for native libraries in executable directory. Update DllImport paths or use NativeLibrary.SetDllImportResolver." \
  "DllImport|LibraryImport|NativeLibrary\.Load" "*.cs"

# --- SDK / MSBUILD ---

scan "SDK/Config" "Medium" \
  "PackageReference without version now raises error" \
  "PackageReference without a Version attribute now raises an error in .NET 10 SDK. Add explicit versions to all PackageReferences or use Directory.Packages.props." \
  "<PackageReference\s+Include=\"[^\"]+\"\s*/>" "*.csproj"

scan "SDK/Config" "Low" \
  "Solution file format defaults to SLNX" \
  "dotnet new sln now defaults to SLNX format. Existing .sln files still work but new solutions use .slnx." \
  "\.sln\b" "*.csproj"

scan "SDK/Config" "Low" \
  "global.json SDK version needs update" \
  "global.json specifies .NET 8 SDK version. Update to .NET 10 SDK version." \
  "\"version\":\s*\"8\." "global.json"

# --- EF CORE ---

scan "EF Core" "Medium" \
  "EF Core detected - agent will perform deep analysis" \
  "Project uses Entity Framework Core. The EF Core upgrade agent will analyze for breaking changes including JSON column type changes, parameterized collection behavior, DateTimeOffset handling, and complex type column naming." \
  "Microsoft\.EntityFrameworkCore|UseNpgsql|UseSqlServer|UseSqlite|DbContext" "*.cs"

scan "EF Core" "Medium" \
  "EF Core package reference detected" \
  "Project references EF Core packages. Check for .NET 10 compatible versions." \
  "Microsoft\.EntityFrameworkCore" "*.csproj"

scan "EF Core" "Medium" \
  "UseAzureSql or compatibility level may trigger JSON column migration" \
  "UseAzureSql or compatibility level config detected. EF Core 10 defaults to JSON column type on Azure SQL / compat level 170+." \
  "UseAzureSql|UseCompatibilityLevel|HasColumnType.*nvarchar" "*.cs"

scan "EF Core" "Low" \
  "ExecuteUpdate/ExecuteUpdateAsync signature changed" \
  "ExecuteUpdateAsync now accepts a regular lambda instead of expression tree. Manually constructed expression trees for SetProperty calls need rewriting." \
  "ExecuteUpdate|ExecuteUpdateAsync|SetPropertyCalls|Expression<Func<SetPropertyCalls" "*.cs"

# --- DEPENDENCY SCANNING ---

scan "Dependencies" "Info" \
  "NuGet package reference found" \
  "Package reference detected. The dependency-checker agent will verify .NET 10 compatibility." \
  "<PackageReference\s+Include=" "*.csproj"

# --- SUMMARY ---

echo "---"
echo "Scan complete. Found $COUNT potential issues." >&2
echo "Total findings: $COUNT"
