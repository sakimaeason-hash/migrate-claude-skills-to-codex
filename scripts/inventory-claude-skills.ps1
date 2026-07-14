param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string[]]$SourcePath,

    [switch]$AsJson
)

$ErrorActionPreference = 'Stop'
$patterns = @(
    'Claude Code',
    '\.claude[/\\]',
    'CLAUDE_PROJECT_DIR',
    'Task tool',
    'Agent tool',
    'TodoWrite',
    'Skill tool',
    'subagent_type',
    'superpowers:'
)

$skillFiles = foreach ($source in $SourcePath) {
    $resolved = (Resolve-Path -LiteralPath $source).Path
    if (Test-Path -LiteralPath $resolved -PathType Leaf) {
        if ((Split-Path -Leaf $resolved) -eq 'SKILL.md') {
            Get-Item -LiteralPath $resolved
        }
        continue
    }

    Get-ChildItem -LiteralPath $resolved -Recurse -File -Filter 'SKILL.md'
}

$records = foreach ($file in ($skillFiles | Sort-Object FullName -Unique)) {
    $content = [IO.File]::ReadAllText($file.FullName)
    $nameMatch = [regex]::Match($content, '(?m)^name:\s*["'']?([^\r\n"'']+)')
    $descriptionMatch = [regex]::Match($content, '(?m)^description:\s*(.+)$')
    $directory = $file.Directory.FullName
    $supportFiles = Get-ChildItem -LiteralPath $directory -Recurse -File |
        Where-Object { $_.FullName -ne $file.FullName } |
        ForEach-Object { $_.FullName.Substring($directory.Length + 1).Replace('\', '/') }
    $residuals = foreach ($pattern in $patterns) {
        if ([regex]::IsMatch($content, $pattern, [Text.RegularExpressions.RegexOptions]::IgnoreCase)) {
            $pattern
        }
    }

    [pscustomobject]@{
        Name = if ($nameMatch.Success) { $nameMatch.Groups[1].Value.Trim() } else { $null }
        Description = if ($descriptionMatch.Success) { $descriptionMatch.Groups[1].Value.Trim() } else { $null }
        Directory = $directory
        SkillFile = $file.FullName
        Sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $file.FullName).Hash
        SupportFileCount = @($supportFiles).Count
        SupportFiles = @($supportFiles)
        ClaudeSpecificPatterns = @($residuals)
    }
}

if ($AsJson) {
    $records | ConvertTo-Json -Depth 5
} else {
    $records
}

