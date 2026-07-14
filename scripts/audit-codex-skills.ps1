param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$RootPath
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $RootPath).Path
$issues = [System.Collections.Generic.List[object]]::new()
$skills = Get-ChildItem -LiteralPath $root -Directory |
    Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') }
$names = @($skills.Name)

foreach ($skill in $skills) {
    $skillFile = Join-Path $skill.FullName 'SKILL.md'
    $content = [IO.File]::ReadAllText($skillFile)
    $nameMatch = [regex]::Match($content, '(?m)^name:\s*["'']?([^\r\n"'']+)')
    $frontmatterName = if ($nameMatch.Success) { $nameMatch.Groups[1].Value.Trim() } else { $null }

    if (-not $frontmatterName) {
        $issues.Add([pscustomobject]@{ Skill = $skill.Name; Type = 'frontmatter'; Detail = 'Missing name' })
    } elseif ($frontmatterName -ne $skill.Name) {
        $issues.Add([pscustomobject]@{ Skill = $skill.Name; Type = 'name-mismatch'; Detail = $frontmatterName })
    }

    if (-not (Test-Path -LiteralPath (Join-Path $skill.FullName 'agents/openai.yaml'))) {
        $issues.Add([pscustomobject]@{ Skill = $skill.Name; Type = 'metadata'; Detail = 'Missing agents/openai.yaml' })
    }

    $residualPattern = '(?i)(CLAUDE_PROJECT_DIR|subagent_type\s*=|Task tool|Agent tool|TodoWrite|superpowers:)'
    foreach ($match in [regex]::Matches($content, $residualPattern)) {
        $issues.Add([pscustomobject]@{ Skill = $skill.Name; Type = 'claude-residual'; Detail = $match.Value })
    }

    foreach ($match in [regex]::Matches($content, '\[[^\]]+\]\(([^)]+)\)')) {
        $link = $match.Groups[1].Value
        if ($link -match '^(https?://|#|mailto:)' -or $link -match '[*<>]') { continue }
        $target = Join-Path $skill.FullName $link
        if (-not (Test-Path -LiteralPath $target)) {
            $issues.Add([pscustomobject]@{ Skill = $skill.Name; Type = 'missing-link'; Detail = $link })
        }
    }

    foreach ($match in [regex]::Matches($content, '\$([a-z][a-z0-9-]+)')) {
        $reference = $match.Groups[1].Value
        if ($reference -notin $names -and $reference -notin @('skill-creator')) {
            $issues.Add([pscustomobject]@{ Skill = $skill.Name; Type = 'missing-skill-reference'; Detail = $reference })
        }
    }
}

[pscustomobject]@{
    RootPath = $root
    SkillCount = @($skills).Count
    IssueCount = $issues.Count
    Issues = @($issues)
}

if ($issues.Count -gt 0) { exit 1 }

